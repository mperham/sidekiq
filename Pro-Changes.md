# Sidekiq Pro Changelog

[Sidekiq Changes](https://github.com/sidekiq/sidekiq/blob/main/Changes.md) | [Sidekiq Pro Changes](https://github.com/sidekiq/sidekiq/blob/main/Pro-Changes.md) | [Sidekiq Enterprise Changes](https://github.com/sidekiq/sidekiq/blob/main/Ent-Changes.md)

Please see [sidekiq.org](https://sidekiq.org/) for more details and how to buy.

8.1.7
---------

- Fix empty parent batch leads to lingering batch [#7121]
- Throttle batch-died cleanup [#7080]

8.1.6
---------

- Ephemeral (discarded if they fail all retries, `dead: false`) jobs were not discarded if they behaved as poison pills, leading to job accumulation in Redis [#7063]
- Tune the bulk scheduled job push within batches to avoid SLOWLOG entries

8.1.5
---------

- Coerce batch created_at to integer [#7049]
- Fix incorrect batch total job count when using autoflush, thx Teddy!

8.1.4
---------

- Garbage collect the `batch-died` data structure in Redis [#7033]
- Enforce a floor of 30 seconds on Batch linger to prevent race conditions when
  firing nested callbacks

8.1.3
---------

- Fix autoflush crash when mixing scheduled and immediate jobs [#6991]

8.1.2
---------

- Add new `autoflush` mode to Batches to flush every N jobs. [#6967]
  The `jobs` block collects all jobs for the Batch and pushes them
  all atomically at the same time but this can use a massive amount of
  memory if your batch has millions of jobs. Enabling autoflush will
  push every N collected jobs but will lose the atomicity.
```ruby
b = Sidekiq::Batch.new
b.autoflush = 1000 # flush to Redis every 1000 jobs
b.jobs do
  # push tons of jobs
end
```

8.1.1
---------

- Interrupted iterable job should not trigger :complete callback [#6889]
- Support for `kiq`

8.1.0
---------

- Support batch tagging and search via API or within the Web UI [#6860]
  **Batch tagging requires Redis 7.4 or Valkey 9.0**
```ruby
b = Sidekiq::Batch.new
b.tags = %w(customer:12345 france)

require "sidekiq/api"
Sidekiq::BatchSet.new.scan_tags("12345") do |bid|
  st = Sidekiq::Batch::Status.new(bid)
end
```
- Remove non-idempotent operation leading to duplicate batch callbacks [#6852]
- Adjust metrics timing calculations to be more accurate

8.0.3
---------

- Warn if passing a single value as options in `batch.on(event, target, options)`.
  Callback options were always meant to be a Hash but the API never validated it.
  This will raise an `ArgumentError` in Pro 9.0. [#6789]
```ruby
batch.on(:success, MyCallback, 1234) # bad
batch.on(:success, MyCallback, "document_id" => 1234) # good
```

8.0.2
---------

- Statsd middleware now sends a new `sidekiq.jobs.perform_dist`
  distribution metric. This type is proprietary to Datadog but provides
  much better statistical visibility into job timing across a cluster.
  You can disable this metric type with:
```ruby
Sidekiq.configure_server { |c| c[:use_datadog_extensions] = false }
```
- Batch success now sends `sidekiq.batch.duration` and `sidekiq.batch.duration_dist`
  metrics for monitoring the total time to execute a batch. You can add tags for
  visibility and filtering within the UI when defining your `success` callback:
```ruby
batch.on(:success, ..., {tags: ["batchtype:OrderProcess"]})
```
- Statsd middleware no longer sends the `sidekiq.jobs.perform` timing
  metric when a job fails since failure can happen for so many reasons;
  timing data is typically not useful for detecting or fixing failures.
- Poison pill logging now accounts for wrapped class names [#6756]

8.0.1
---------

- Standardize batch callback timestamps as integer millis [#6644]

8.0.0
---------

- Please read the **[upgrade notes](https://github.com/sidekiq/sidekiq/blob/main/docs/Pro-8.0-Upgrade.md)** before upgrading major versions.
  The Sidekiq::Batch data model has changed and requires you to run the latest 7.3.x to ensure data compatibility.
- **BREAKING** All Pro/Enterprise Statsd metrics are now prefixed with `sidekiq.`. [#6337]
  Customers are advised to remove `namespace: 'sidekiq'` or similar from their Statsd configration.
- **BREAKING** Batch's `failure_info` structure and API have been replaced
  with `failed_jids` in order to reduce duplicate data within Redis. [#6580]
- Batch's callback tracking has been refactored to use modern Redis commands and structures.
- Sidekiq::Batch's `created_at` is now stored as Integer milliseconds rather than a Float.
- Sidekiq::Web internal refactoring [#6532]
- Atomic scheduler performance tuning [#6609]
- Discard poison pill jobs with `dead: false` [#6628]

7.3.7
---------

- Fix iterable job interruption within batch triggering premature :complete callback [#6889]
- Fix super_fetch orphan recovery on Dragonfly

7.3.6
---------

- Batch data model forward compatibility [#6594]
  Make sure you update to this version and run it for several weeks before upgrading to 8.0.
  8.0 will not work with batch data created before this version.
- Fix batch pagination [#6577]
- Fix super_fetch script when running on DragonflyDB

7.3.5
---------

- Fix pause/unpause [#6574]
- Relax metric connection pool sizing [#6560]

7.3.4
---------

- Add new `distribution` and `distribution_time` metrics [#6534]
- `time` metrics no longer hold a Statsd connection while timing the block
- Fix queue pause affecting all applications using the same Redis instance,
  even if using different DB indexes. [#6528]
- Fix broken filter links on Batch details page
- Use backported APIs for Web extension

7.3.3
---------

- Don't issue Batch::Empty jobs when reopening but adding zero jobs [#6489]

7.3.2
---------

- Fix missing `success_at` in batch callbacks [#6463]
- Add `Sidekiq::Pro.gem_version` API

7.3.1
---------

- Adjust Batch CSS for better accessibility [#6387]
- Adjust reliable scheduler for compatibility with DragonflyDB [dragonflydb/dragonfly#2442]

7.3.0
---------

- Remove `base64` gem dependency.

7.2.1
---------

- Add explicit `base64` gem dependency for Ruby 3.3 compatibility

7.2.0
---------

- Adjust redis-client API usage for Sidekiq 7.2

7.1.6
---------

- Nested batches can now execute inline [#6057]

7.1.5
---------

- Remove filtering functionality, now open source in Sidekiq [#6036]

7.1.4
---------

- Raise error instead of silently dropping jobs due to buffer overflow in reliable push [#5909]
- Add Polish translations

7.1.3
---------

- Handle ISO8601 dates as enqueued_at values [#5937]
- Add Korean locale [#3951, @yesh4gvm]

7.1.2
---------

- Empty batch job now uses the configured default queue [#5914]
- Handle Oj-created `enqueued_at` String values in the reliable scheduler [#4768]

7.1.1
---------

- Fix empty batch support [#5903]

7.1.0
---------

- **SEMANTIC CHANGE**: Empty batches now automatically create an empty job.
  This ensures callbacks are fired even if no jobs are created. The behavior
  of empty batches has always been documented as undefined so this is not
  considered a breaking change.
- Add `complete_at`, `success_at` and `death_at` timestamps to `S::Batch::Status`, which track when that batch callback was triggered. [#5818]
- Refactor all `*_at` Batch APIs to consistently return `Time` objects [#5837]

7.0.10
---------

- Increase fetch timeout to minimize ReadTimeoutError [#5874]
- Add Hindi locale [gaurish]

7.0.9
---------

- Dead JIDs on the Batch page are now linked so you can quickly jump to them in Dead
- Fix unnecessary Redis pool creation [#5830]
- Fix network logic which could have resulted in pause/unpause not working [#5834]

7.0.8
---------

- Fix redis-client API usage which could result in stuck Redis connections [#5823]

7.0.7
---------

- Add Farsi translations
- Fix death callback firing multiple times per batch [#5740]

7.0.6
---------

- Fix random fetching with super_fetch [#5726]
- Fix config issue with reliable_push [#5698]

7.0.4, 7.0.5
---------

- Fixes for the `pending` fix [#5689]

7.0.3
---------

- Adjust statsd middleware to not hold an open connection while executing a job [#5684]

7.0.2
---------

- Clamp Batch `pending` to 0 [#5659]
- Drop Batch pub/sub feature [#5645]

7.0.1
---------

- Fix eager connection to Redis when activating reliable_push [#5606]

7.0.0
---------

- Componentize and capsulize Pro functionality for Sidekiq 7.
- Add DE locale

5.5.7, 5.5.8
---------

- Fix typo in `pending` fix [#5689]

5.5.6
---------

- Clamp Batch `pending` to 0 [#5659]

5.5.5
---------

- Lock Sidekiq Pro 5.x to Sidekiq 6.x.
- Update IT localization

5.5.4
---------

- Fix batch "pending == -1" race condition [#5524]

5.5.3
---------

- Remove Redis 4.8.0 deprecation warnings

5.5.2
---------

- Fix overly aggressive orphan check with large Sidekiq clusters [#5435]

5.5.1
---------

- Unbreak queue pausing [#5382]

5.5.0
---------

- DEPRECATION: remove support for statsd-ruby via `Sidekiq::Pro.statsd`.
  dogstatsd-ruby will be the only supported statsd library in 6.0. [#5212]
- Add `Sidekiq.via` API for targeting shards [#5269]
```ruby
SHARD1 = ConnectionPool.new { Redis.new(db: 0) }
SHARD2 = ConnectionPool.new { Redis.new(db: 1) }
Sidekiq.via(SHARD2) do
  Sidekiq::Queue.all.sum(&:size)
end
```
- Excise "worker" terminology from codebase [#4955]
- Ensure batch callback metrics are always fired [#5217]
- Added `error_type` tag for `job.failures` metrics [#5211]
- Internal refactoring for Sidekiq 6.5.
- Requires Sidekiq 6.5.

5.3.1
---------

- Ensure sidekiq-pro/web pulls in sharding support [#5153]
- Fix pipeline/multi deprecation in redis-rb 4.6.
- Fix namespace issue with dogstatsd-ruby in Ruby 3+ [#5094]

5.3.0
---------

- Fix thread-safety issue with Sidekiq::Pro::Config
- Allow job-specific options in Statsd metrics [#5037]
```ruby
# add to your initializer
Sidekiq::Middleware::Server::Statsd.options = ->(klass, job, q) do
  {tags: ["worker:#{klass}", "queue:#{q}"]}.tap do |h|
    h[:tags] << "tenant:#{job['tenant_id']}" if job["tenant_id"]
  end
end
```

5.2.4
---------

- Initialize paused queue set before allowing jobs to be fetched [#4975]

5.2.3
---------

- Reduce superfluous logging of Redis errors [#4969]
- Display dead JIDs on Batch details page [#4926]

5.2.2
---------

- Include poison pill info in super_fetch's orphan handler [#4859]
- Use Sidekiq::Batch::Immutable error so race conditions can easily be caught [#4845]
- Fix sharded UI not using middleware in Sidekiq 6.2 [#4843]
- Compatibility with dogstatsd-ruby 4.x and 5.x [#4863]

5.2.1
---------

- Propagate death callbacks to parent batches [#4774]
- Allow customization of Batch linger to quickly reclaim memory in Redis [#4772]
- Fix disappearing processes in Busy due to super_fetch initialization when used in
  tandem with `SIDEKIQ_PRELOAD_APP=1` in `sidekiqswarm`. [#4733]

5.2.0
---------

- The Sidekiq Pro and Enterprise gem servers now `bundle install` much faster with **Bundler 2.2+** [#4158]
- Fix issue with reliable push and multiple shards [#4669]
- Fix Pro memory leak due to fetch refactoring in Sidekiq 6.1 [#4652]
- Gracefully handle poison pill jobs [#4633]
- Remove support for multi-shard batches [#4642]
- Rename `Sidekiq::Rack::BatchStatus` to `Sidekiq::Pro::BatchStatus` [#4655]

5.1.1
---------

- Fix broken basic fetcher [#4616]

5.1.0
---------

- Remove old Statsd metrics with `WorkerName` in the name [#4377]
```
job.WorkerName.count -> job.count with tag worker:WorkerName
job.WorkerName.perform -> job.perform with tag worker:WorkerName
job.WorkerName.failure -> job.failure with tag worker:WorkerName
```
- Remove `concurrent-ruby` gem dependency [#4586]
- Update `constantize` for batch callbacks. [#4469]
- Add queue tag to `jobs.recovered.fetch` metric [#4594]
- Refactor Pro's fetch infrastructure [#4602]

5.0.1
---------

- Rejigger batch failures UI to add direct links to retries and scheduled jobs [#4209]
- Delete batch data with `UNLINK` [#4155]
- Fix bug where a scheduled job can lose its scheduled time when using reliable push [#4267]
- Sidekiq::JobSet#scan and #find_job APIs have been promoted to Sidekiq OSS. [#4259]

5.0.0
---------

- There is no significant migration from Sidekiq Pro 4.0 to 5.0
  but make sure you read the [update notes for Sidekiq
6.0](https://github.com/sidekiq/sidekiq/blob/main/docs/6.0-Upgrade.md).
- Removed various deprecated APIs and associated warnings.
- **BREAKING CHANGE** Remove the `Sidekiq::Batch::Status#dead_jobs` API in favor of
  `Sidekiq::Batch::Status#dead_jids`. [#4217]
- Update Sidekiq Pro codebase to use StandardRB formatting
- Fix lingering "b-XXX-died" elements in Redis which could cause
  excessive memory usage. [#4217]
- Add ES translations, see issues [#3949](https://github.com/sidekiq/sidekiq/issues/3949) and [#3951](https://github.com/sidekiq/sidekiq/issues/3951) to add your own language.

4.0.5
---------

- Increase super\_fetch retriever thread count from 1 to 2 to make it
  less sensitive to Redis latency.
- Better handling of invalid job JSON by reliable scheduler [#4053]
- Added ZH, PT, JA and RU translations.

4.0.4
---------

- Update Sidekiq::Client patches to work with new Module#prepend
  mechanism in Sidekiq 5.2.0. [#3930]

4.0.3
---------

- Add at\_exit handler to push any saved jobs in `reliable_push` when exiting. [#3823]
- Implement batch death callback.  This is fired the first time a job within a batch dies. [#3841]
```ruby
batch = Sidekiq::Batch.new
batch.on(:death, ...)
```

4.0.2
---------

- Remove super\_fetch edge case leading to an unnecessary `sleep(1)`
  call and resulting latency [#3790]
- Fix possible bad statsd metric call on super\_fetch startup
- Remove superfluous `freeze` calls on Strings [#3759]

4.0.1
---------

- Fix incompatibility with the statsd-ruby gem [#3740]
- Add tags to Statsd metrics when using Datadog [#3744]

4.0.0
---------

- See the [Sidekiq Pro 4.0](docs/Pro-4.0-Upgrade.md) release notes.


3.7.1
---------

- Deprecate timed\_fetch.  Switch to super\_fetch:
```ruby
config.super_fetch!
```


3.7.0
---------

- Refactor batch job success/failure to gracefully handle several edge
  cases with regard to Sidekiq::Shutdown.  This should greatly reduce
  the chances of seeing the long-standing "negative pending count" problem. [#3710]


3.6.1
---------

- Add support for Datadog::Statsd, it is the recommended Statsd client.  [#3699]
```ruby
Sidekiq::Pro.dogstatsd = ->{ Datadog::Statsd.new("metrics.example.com", 8125) }
```
- Size the statsd connection pool based on Sidekiq's concurrency [#3700]


3.6.0
---------

This release overhauls the Statsd metrics support and adds more
metrics for tracking Pro feature usage.  In your initializer:
```ruby
Sidekiq::Pro.statsd = ->{ ::Statsd.new("127.0.0.1", 8125) }
```
Sidekiq Pro will emit more metrics to Statsd:
```
jobs.expired - when a job is expired
jobs.recovered.push - when a job is recovered by reliable_push after network outage
jobs.recovered.fetch - when a job is recovered by super_fetch after process crash
batch.created - when a batch is created
batch.complete - when a batch is completed
batch.success - when a batch is successful
```
Sidekiq Pro's existing Statsd middleware has been rewritten to leverage the new API.
Everything should be backwards compatible with one deprecation notice.


3.5.4
---------

- Fix case in SuperFetch where Redis downtime can lead to processor thread death [#3684]
- Fix case where TimedFetch might not recover some pending jobs
- Fix edge case in Batch::Status#poll leading to premature completion [#3640]
- Adjust scan API to check 100 elements at a time, to minimize network round trips
  when scanning large sets.

3.5.3
---------

- Restore error check for super\_fetch's job ack [#3601]
- Trim error messages saved in Batch's failure hash, preventing huge
  messages from bloating Redis. [#3570]

3.5.2
---------

- Fix `Status#completed?` when run against a Batch that had succeeded
  and was deleted. [#3519]

3.5.1
---------

- Work with Sidekiq 5.0.2+
- Improve performance of super\_fetch with weighted queues [#3489]

3.5.0
---------

- Add queue pause/unpause endpoints for scripting via curl [#3445]
- Change how super\_fetch names private queues to avoid hostname/queue clashes. [#3443]
- Re-implement `Sidekiq::Queue#delete_job` to avoid O(n) runtime [#3408]
- Batch page displays Pending JIDs if less than 10 [#3130]
- Batch page has a Search button to find associated Retries [#3130]
- Make Batch UI progress bar more friendly to the colorblind [#3387]

3.4.5
---------

- Fix potential job loss with reliable scheduler when lots of jobs are scheduled
  at precisely the same time. Thanks to raivil for his hard work in
  reproducing the bug. [#3371]

3.4.4
---------

- Optimize super\_fetch shutdown to restart jobs quicker [#3249]

3.4.3
---------

- Limit reliable scheduler to enqueue up to 100 jobs per call, minimizing Redis latency [#3332]
- Fix bug in super\_fetch logic for queues with `_` in the name [#3339]

3.4.2
---------

- Add `Batch::Status#invalidated?` API which returns true if any/all
  JIDs were invalidated within the batch. [#3326]

3.4.1
---------

- Allow super\_fetch's orphan job check to happen as often as every hour [#3273]
- Officially deprecate reliable\_fetch algorithm, I now recommend you use `super_fetch` instead:
```ruby
Sidekiq.configure_server do |config|
  config.super_fetch!
end
```
Also note that Sidekiq's `-i/--index` option is no longer used/relevant with super\_fetch.
- Don't display "Delete/Retry All" buttons when filtering in Web UI [#3243]
- Reimplement Sidekiq::JobSet#find\_job with ZSCAN [#3197]

3.4.0
---------

- Introducing the newest reliable fetching algorithm: `super_fetch`!  This
  algorithm will replace reliable\_fetch in Pro 4.0.  super\_fetch is
  bullet-proof across all environments, no longer requiring stable
  hostnames or an index to be set per-process. [#3077]
```ruby
Sidekiq.configure_server do |config|
  config.super_fetch!
end
```
  Thank you to @jonhyman for code review and the Sidekiq Pro customers that
  beta tested super\_fetch.

3.3.3
---------

- Update Web UI extension to work with Sidekiq 4.2.0's new Web UI. [#3075]

3.3.2
---------

- Minimize batch memory usage after success [#3083]
- Extract batch's 24 hr linger expiry to a LINGER constant so it can be tuned. [#3011]

3.3.1
---------

- If environment is unset, treat it as development so reliable\_fetch works as before 3.2.2.

3.3.0
---------

- Don't delete batches immediately upon success but set a 24 hr expiry, this allows
  Sidekiq::Batch::Status#poll to work, even after batch success. [#3011]
- New `Sidekiq::PendingSet#destroy(jid)` API to remove poison pill jobs [#3015]

3.2.2
---------

- A default value for -i is only set in development now, staging or
  other environments must set an index if you wish to use reliable\_fetch. [#2971]
- Fix nil dereference when checking for jobs over timeout in timed\_fetch


3.2.1
---------

- timed\_fetch now works with namespaces.  [ryansch]


3.2.0
---------

- Fixed detection of missing batches, `NoSuchBatch` should be raised
  properly now if `Sidekiq::Batch.new(bid)` is called on a batch no
  longer in Redis.
- Remove support for Pro 1.x format batches.  This version will no
  longer seamlessly process batches created with Sidekiq Pro 1.x.
  As always, upgrade one major version at a time to ensure a smooth
  transition.
- Fix edge case where a parent batch could expire before a child batch
  was finished processing, leading to missing batches [#2889]

2.1.5
---------

- Fix edge case where a parent batch could expire before a child batch
  was finished processing, leading to missing batches [#2889]

3.1.0
---------

- New container-friendly fetch algorithm: `timed_fetch`.  See the
  [wiki documentation](https://github.com/sidekiq/sidekiq/wiki/Pro-Reliability-Server)
  for trade offs between the two reliability options.  You should
  use this if you are on Heroku, Docker, Amazon ECS or EBS or
  another container-based system.


3.0.6
---------

- Fix race condition on reliable fetch shutdown

3.0.5
---------

- Statsd metrics now account for ActiveJob class names
- Allow reliable fetch internals to be overridden [jonhyman]

3.0.4
---------

- Queue pausing no longer requires reliable fetch. [#2786]

3.0.3, 2.1.4
------------

- Convert Lua-based `Sidekiq::Queue#delete_by_class` to Ruby-based, to
  avoid O(N^2) performance and possible Redis failure. [#2806]

3.0.2
-----------

- Make job registration with batch part of the atomic push so batch
  metadata can't get out of sync with the job data. [#2714]

3.0.1
-----------

- Remove a number of Redis version checks since we can assume 2.8+ now.
- Fix expiring jobs client middleware not loaded on server

3.0.0
-----------

- See the [Pro 3.0 release notes](docs/Pro-3.0-Upgrade.md).

2.1.3
-----------

- Don't enable strict priority if using weighted queueing like `-q a,1 -q b,1`
- Safer JSON mangling in Lua [#2639]

2.1.2
-----------

- Lock Sidekiq Pro 2.x to Sidekiq 3.x.

2.1.1
-----------

- Make ShardSet lazier so Redis can first be initialized at startup. [#2603]


2.1.0
-----------

- Explicit support for sharding batches.  You list your Redis shards and
  Sidekiq Pro will randomly spread batches across the shards.  The BID
  will indicate which shard contains the batch data.  Jobs within a
  batch may be spread across all shards too. [#2548, jonhyman]
- Officially deprecate Sidekiq::Notifications code.  Notifications have
  been undocumented for months now. [#2575]


2.0.8
-----------

- Fix reliable scheduler mangling large numeric arguments.  Lua's CJSON
  library cannot accurately encode numbers larger than 14 digits! [#2478]

2.0.7
-----------

- Optimize delete of enormous batches (100,000s of jobs) [#2458]

2.0.6, 1.9.3
--------------

- CSRF protection in Sidekiq 3.4.2 broke job filtering in the Web UI [#2442]
- Sidekiq Pro 1.x is now limited to Sidekiq < 3.5.0.

2.0.5
-----------

- Atomic scheduler now sets `enqueued_at` [#2414]
- Batches now account for jobs which are stopped by client middleware [#2406]
- Ignore redundant calls to `Sidekiq::Client.reliable_push!` [#2408]

2.0.4
-----------

- Reliable push now supports sharding [#2409]
- Reliable push now only catches Redis exceptions [#2307]

2.0.3
-----------

- Display Batch callback data on the Batch details page. [#2347]
- Fix incompatibility with Pro Web and Rack middleware. [#2344] Thank
  you to Jason Clark for the tip on how to fix it.

2.0.2
-----------

- Multiple Web UIs can now run in the same process. [#2267] If you have
  multiple Redis shards, you can mount UIs for all in the same process:
```ruby
POOL1 = ConnectionPool.new { Redis.new(:url => "redis://localhost:6379/0") }
POOL2 = ConnectionPool.new { Redis.new(:url => "redis://localhost:6378/0") }

mount Sidekiq::Pro::Web => '/sidekiq' # default
mount Sidekiq::Pro::Web.with(redis_pool: POOL1), at: '/sidekiq1', as: 'sidekiq1' # shard1
mount Sidekiq::Pro::Web.with(redis_pool: POOL2), at: '/sidekiq2', as: 'sidekiq2' # shard2
```
- **SECURITY** Fix batch XSS in error data.  Thanks to moneybird.com for
  reporting the issue.

2.0.1
-----------

- Add `batch.callback_queue` so batch callbacks can use a higher
  priority queue than jobs. [#2200]
- Gracefully recover if someone runs `SCRIPT FLUSH` on Redis. [#2240]
- Ignore errors when attempting `bulk_requeue`, allowing clean shutdown

2.0.0
-----------

- See [the Upgrade Notes](docs/Pro-2.0-Upgrade.md) for detailed notes.

1.9.2
-----------

- As of 1/1/2015, Sidekiq Pro is hosted on a new dedicated server.
  Happy new year and let's hope for 100% uptime!
- Fix bug in reliable\_fetch where jobs could be duplicated if a Sidekiq
  process crashed and you were using weighted queues. [#2120]

1.9.1
-----------

- **SECURITY** Fix XSS in batch description, thanks to intercom.io for reporting the
  issue.  If you don't use batch descriptions, you don't need the fix.

1.9.0
-----------

- Add new expiring jobs feature [#1982]
- Show batch expiration on Batch details page [#1981]
- Add '$' batch success token to the pubsub support. [#1953]


1.8.0
-----------

- Fix race condition where Batches can complete
  before they have been fully defined or only half-defined. Requires
  Sidekiq 3.2.3. [#1919]


1.7.6
-----------

- Quick release to verify #1919


1.7.5
-----------

- Fix job filtering within the Dead tab.
- Add APIs and wiki documentation for invalidating jobs within a batch.


1.7.4
-----------

- Awesome ANSI art startup banner!


1.7.3
-----------

- Batch callbacks should use the same queue as the associated jobs.

1.7.2
-----------

- **DEPRECATION** Use `Batch#on(:complete)` instead of `Batch#notify`.
  The specific Campfire, HipChat, email and other notification schemes
  will be removed in 2.0.0.
- Remove batch from UI when successful. [#1745]
- Convert batch callbacks to be asynchronous jobs for error handling [#1744]

1.7.1
-----------

- Fix for paused queues being processed for a few seconds when starting
  a new Sidekiq process.
- Add a 5 sec delay when starting reliable fetch on Heroku to minimize
  any duplicate job processing with another process shutting down.

1.7.0
-----------

- Add ability to pause reliable queues via API.
```ruby
q = Sidekiq::Queue.new("critical")
q.pause!
q.paused? # => true
q.unpause!
```

Sidekiq polls Redis every 10 seconds for paused queues so pausing will take
a few seconds to take effect.

1.6.0
-----------

- Compatible with Sidekiq 3.

1.5.1
-----------

- Due to a breaking API change in Sidekiq 3.0, this version is limited
  to Sidekiq 2.x.

1.5.0
-----------

- Fix issue on Heroku where reliable fetch could orphan jobs [#1573]


1.4.3
-----------

- Reverse sorting of Batches in Web UI [#1098]
- Refactoring for Sidekiq 3.0, Pro now requires Sidekiq 2.17.5

1.4.2
-----------

- Tolerate expired Batches in the web UI.
- Fix 100% CPU usage when using weighted queues and reliable fetch.

1.4.1
-----------

- Add batch progress bar to batch detail page. [#1398]
- Fix race condition in initializing Lua scripts


1.4.0
-----------

- Default batch expiration has been extended to 3 days, from 1 day previously.
- Batches now sort in the Web UI according to expiry time, not creation time.
- Add user-configurable batch expiry.  If your batches might take longer
  than 72 hours to process, you can extend the expiration date.

```ruby
b = Sidekiq::Batch.new
b.expires_in 5.days
...
```

1.3.2
-----------

- Lazy load Lua scripts so a Redis connection is not required on bootup.

1.3.1
-----------

- Fix a gemspec packaging issue which broke the Batch UI.

1.3.0
-----------

Thanks to @jonhyman for his contributions to this Sidekiq Pro release.

This release includes new functionality based on the SCAN command newly
added to Redis 2.8.  Pro still works with Redis 2.4 but some
functionality will be unavailable.

- Job Filtering in the Web UI!
  You can now filter retries and scheduled jobs in the Web UI so you
  only see the jobs relevant to your needs.  Queues cannot be filtered;
  Redis does not provide the same SCAN operation on the LIST type.
  **Redis 2.8**
  ![Filtering](https://f.cloud.github.com/assets/2911/1619465/f47529f2-5657-11e3-8cd1-33899eb72aad.png)
- SCAN support in the Sidekiq::SortedSet API.  Here's an example that
  finds all jobs which contain the substring "Warehouse::OrderShip"
  and deletes all matching retries.  If the set is large, this API
  will be **MUCH** faster than standard iteration using each.
  **Redis 2.8**
```ruby
  Sidekiq::RetrySet.new.scan("Warehouse::OrderShip") do |job|
    job.delete
  end
```

- Sidekiq::Batch#jobs now returns the set of JIDs added to the batch.
- Sidekiq::Batch#jids returns the complete set of JIDs associated with the batch.
- Sidekiq::Batch#remove\_jobs(jid, jid, ...) removes JIDs from the set, allowing early termination of jobs if they become irrelevant according to application logic.
- Sidekiq::Batch#include?(jid) allows jobs to check if they are still
  relevant to a Batch and exit early if not.
- Sidekiq::SortedSet#find\_job(jid) now uses server-side Lua if possible **Redis 2.6** [jonhyman]
- The statsd integration now sets global job counts:
```ruby
  jobs.count
  jobs.success
  jobs.failure
```

- Change shutdown logic to push leftover jobs in the private queue back
  into the public queue when shutting down with Reliable Fetch.  This
  allows the safe decommission of a Sidekiq Pro process when autoscaling. [jonhyman]
- Add support for weighted random fetching with Reliable Fetch [jonhyman]
- Pro now requires Sidekiq 2.17.0

1.2.5
-----------

- Convert Batch UI to use Sidekiq 2.16's support for extension localization.
- Update reliable\_push to work with Sidekiq::Client refactoring in 2.16
- Pro now requires Sidekiq 2.16.0

1.2.4
-----------

- Convert Batch UI to Bootstrap 3
- Pro now requires Sidekiq 2.15.0
- Add Sidekiq::Batch::Status#delete [#1205]

1.2.3
-----------

- Pro now requires Sidekiq 2.14.0
- Fix bad exception handling in batch callbacks [#1134]
- Convert Batch UI to ERB

1.2.2
-----------

- Problem with reliable fetch which could lead to lost jobs when Sidekiq
  is shut down normally.  Thanks to MikaelAmborn for the report. [#1109]

1.2.1
-----------

- Forgot to push paging code necessary for `delete_job` performance.

1.2.0
-----------

- **LEAK** Fix batch key which didn't expire in Redis.  Keys match
  /b-[a-f0-9]{16}-pending/, e.g. "b-4f55163ddba10aa0-pending" [#1057]
- **Reliable fetch now supports multiple queues**, using the algorithm spec'd
  by @jackrg [#1102]
- Fix issue with reliable\_push where it didn't return the JID for a pushed
  job when sending previously cached jobs to Redis.
- Add fast Sidekiq::Queue#delete\_job(jid) API which leverages Lua so job lookup is
  100% server-side.  Benchmark vs Sidekiq's Job#delete API. **Redis 2.6**

```
Sidekiq Pro API
  0.030000   0.020000   0.050000 (  1.640659)
Sidekiq API
 17.250000   2.220000  19.470000 ( 22.193300)
```

- Add fast Sidekiq::Queue#delete\_by\_class(klass) API to remove all
  jobs of a given type.  Uses server-side Lua for performance. **Redis 2.6**

1.1.0
-----------

- New `sidekiq/pro/reliable_push` which makes Sidekiq::Client resiliant
  to Redis network failures. [#793]
- Move `sidekiq/reliable_fetch` to `sidekiq/pro/reliable_fetch`


1.0.0
-----------

- Sidekiq Pro changelog moved to mperham/sidekiq for public visibility.
- Add new Rack endpoint for easy polling of batch status via JavaScript.  See `sidekiq/rack/batch_status`

0.9.3
-----------

- Fix bad /batches path in Web UI
- Fix Sinatra conflict with sidekiq-failures

0.9.2
-----------

- Fix issue with lifecycle notifications not firing.

0.9.1
-----------

- Update due to Sidekiq API changes.

0.9.0
-----------

- Rearchitect Sidekiq's Fetch code to support different fetch
strategies.  Add a ReliableFetch strategy which works with Redis'
RPOPLPUSH to ensure we don't lose messages, even when the Sidekiq
process crashes unexpectedly. [mperham/sidekiq#607]

0.8.2
-----------

- Reimplement existing notifications using batch on_complete events.

0.8.1
-----------

- Rejigger batch callback notifications.


0.8.0
-----------

- Add new Batch 'callback' notification support, for in-process
  notification.
- Symbolize option keys passed to Pony [mperham/sidekiq#603]
- Batch no longer requires the Web UI since Web UI usage is optional.
  You must require is manually in your Web process:

```ruby
require 'sidekiq/web'
require 'sidekiq/batch/web'
mount Sidekiq::Web => '/sidekiq'
```


0.7.1
-----------

- Worker instances can access the associated jid and bid via simple
  accessors.
- Batches can now be modified while being processed so, e.g. a batch
  job can add additional jobs to its own batch.

```ruby
def perform(...)
  batch = Sidekiq::Batch.new(bid) # instantiate batch associated with this job
  batch.jobs do
    SomeWorker.perform_async # add another job
  end
end
```

- Save error backtraces in batch's failure info for display in Web UI.
- Clean up email notification a bit.


0.7.0
-----------

- Add optional batch description
- Mutable batches.  Batches can now be modified to add additional jobs
  at runtime.  Example would be a batch job which needs to create more
  jobs based on the data it is processing.

```ruby
batch = Sidekiq::Batch.new(bid)
batch.jobs do
  # define more jobs here
end
```
- Fix issues with symbols vs strings in option hashes


0.6.1
-----------

- Webhook notification support


0.6
-----------

- Redis pubsub
- Email polish


0.5
-----------

- Batches
- Notifications
- Statsd middleware
