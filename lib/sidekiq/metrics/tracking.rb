# frozen_string_literal: true

require "time"
require "sidekiq"
require "sidekiq/metrics/shared"

# This file contains the components which track execution metrics within Sidekiq.
module Sidekiq
  module Metrics
    class ExecutionTracker
      include Sidekiq::Component

      def initialize(config)
        @config = config
        reset_instance_variables
        @lock = Mutex.new
      end

      def track(queue, klass)
        start = mono_ms
        time_ms = 0
        failed = false
        begin
          begin
            yield
          ensure
            finish = mono_ms
            time_ms = finish - start
          end
        rescue JobRetry::Skip
          # This is raised when iterable job is interrupted.
          raise
        rescue Exception
          failed = true
          raise
        ensure
          @lock.synchronize {
            @procd[klass] += 1
            @total_p += 1
            if failed
              @fails[klass] += 1
              @total_f += 1
            else
              # We don't track time for failed jobs as they can have very unpredictable
              # execution times. more important to know average time for successful jobs so we
              # can better recognize when a perf regression is introduced.
              @grams[klass].record_time(time_ms)
              @millis[klass] += time_ms
            end
          }
        end
      end

      # LONG_TERM = 90 * 24 * 60 * 60
      MID_TERM = 3 * 24 * 60 * 60
      SHORT_TERM = 8 * 60 * 60

      def flush(time = Time.now)
        total_p, total_f, procd, fails, millis, grams = reset
        return if total_p == 0 && total_f == 0

        now = time.utc
        # nowdate = now.strftime("%Y%m%d")
        # "250214|8:43" is the 1 minute bucket for Feb 14 2025, 08:43
        nowshort = now.strftime("%y%m%d|%-H:%M")
        # "250214|8:4" is the 10 minute bucket for Feb 14 2025, 08:43
        nowmid = nowshort[0..-2]
        count = 0

        redis do |conn|
          # persist fine-grained histogram data
          if grams.size > 0
            conn.pipelined do |pipe|
              grams.each do |_, gram|
                gram.persist(pipe, now)
              end
            end
          end

          # persist coarse grained execution count + execution millis.
          # note as of today we don't use or do anything with the
          # daily or hourly rollups.
          [
            # ["j", nowdate, LONG_TERM],
            ["j", nowmid, MID_TERM],
            ["j", nowshort, SHORT_TERM]
          ].each do |prefix, bucket, ttl|
            conn.pipelined do |xa|
              stats = "#{prefix}|#{bucket}"
              procd.each_pair do |klass, value|
                xa.hincrby stats, "#{klass}|p", value
                count += 1
              end
              fails.each_pair do |klass, value|
                xa.hincrby stats, "#{klass}|f", value
                count += 1
              end
              millis.each_pair do |klass, value|
                xa.hincrby stats, "#{klass}|ms", value
                count += 1
              end
              xa.expire(stats, ttl)
            end
          end
          logger.debug "Flushed #{count} metrics"
          count
        end
      end

      private

      def reset
        # Allocate the replacement state before taking the lock so the
        # critical section only swaps references and does not allocate.
        procd, fails, millis, grams = build_state
        total_p = total_f = nil
        old_procd = old_fails = old_millis = old_grams = nil
        @lock.synchronize {
          total_p = @total_p
          total_f = @total_f
          old_procd = @procd
          old_fails = @fails
          old_millis = @millis
          old_grams = @grams
          @total_p = 0
          @total_f = 0
          @procd = procd
          @fails = fails
          @millis = millis
          @grams = grams
        }
        [total_p, total_f, old_procd, old_fails, old_millis, old_grams]
      end

      def build_state
        [
          Hash.new(0),
          Hash.new(0),
          Hash.new(0),
          Hash.new { |hash, key| hash[key] = Histogram.new(key) }
        ]
      end

      def reset_instance_variables
        @total_p = 0
        @total_f = 0
        @procd, @fails, @millis, @grams = build_state
      end
    end

    class Middleware
      include Sidekiq::ServerMiddleware

      def initialize(options)
        @exec = options
      end

      def call(_instance, hash, queue, &block)
        @exec.track(queue, hash["wrapped"] || hash["class"], &block)
      end
    end
  end
end

Sidekiq.configure_server do |config|
  exec = Sidekiq::Metrics::ExecutionTracker.new(config)
  config.server_middleware do |chain|
    chain.add Sidekiq::Metrics::Middleware, exec
  end
  config.on(:beat) do
    exec.flush
  end
  config.on(:exit) do
    exec.flush
  end
end
