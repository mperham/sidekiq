# frozen_string_literal: true

require_relative "helper"
require "sidekiq/web"
require "yaml"

class Helpers
  include Sidekiq::WebHelpers

  def initialize(params = {})
    @thehash = default.merge(params)
  end

  def request
    self
  end

  def settings
    self
  end

  def locales
    ["web/locales"]
  end

  def config
    self
  end

  def env
    @thehash
  end

  def default
    {}
  end

  def session
    {}
  end

  def csp_nonce
    "12345678deadbeef"
  end

  def path_info
    @thehash[:path_info]
  end
end

describe "Web helpers" do
  before do
    Sidekiq.redis { |c| c.flushdb }
  end

  it "tests script_tag" do
    obj = Helpers.new
    assert_equal "<script type=\"text/javascript\" nonce=\"12345678deadbeef\" src=\"/sidekiq.js\"></script>", obj.script_tag("sidekiq.js")
  end

  it "tests style_tag" do
    obj = Helpers.new
    assert_equal ["<link type=\"text/css\" media=\"screen\" rel=\"stylesheet\" nonce=\"12345678deadbeef\" href=\"/sidekiq.css\" />"], obj.style_tag("sidekiq.css")
  end

  it "tests locale determination" do
    obj = Helpers.new
    assert_equal "en", obj.locale

    obj = Helpers.new("HTTP_ACCEPT_LANGUAGE" => "en-US,EN;q=0.9,es;q=0.8,zh-TW;q=0.7,zh;q=0.6")
    assert_equal "en", obj.locale

    obj = Helpers.new("HTTP_ACCEPT_LANGUAGE" => "en-US,es-MX;q=0.9")
    assert_equal "en", obj.locale

    obj = Helpers.new("HTTP_ACCEPT_LANGUAGE" => "ES-MX,EN-CA;q=0.9")
    assert_equal "es", obj.locale

    obj = Helpers.new("HTTP_ACCEPT_LANGUAGE" => "fr-FR,fr;q=0.8,en-US;q=0.6,en;q=0.4,ru;q=0.2")
    assert_equal "fr", obj.locale

    obj = Helpers.new("HTTP_ACCEPT_LANGUAGE" => "zh-CN,zh;q=0.8,en-US;q=0.6,en;q=0.4,ru;q=0.2")
    assert_equal "zh-CN", obj.locale

    obj = Helpers.new("HTTP_ACCEPT_LANGUAGE" => "zh-TW,zh;q=0.8,en-US;q=0.6,en;q=0.4,ru;q=0.2")
    assert_equal "zh-TW", obj.locale

    obj = Helpers.new("HTTP_ACCEPT_LANGUAGE" => "zh-HK,zh;q=0.9,ja-JP;q=0.8")
    assert_equal "ja", obj.locale

    # "en" comes first but "sv" has a higher quality value
    obj = Helpers.new("HTTP_ACCEPT_LANGUAGE" => "en-US,en;q=0.4,sv-SE;q=0.8,sv;q=0.6")
    assert_equal "sv", obj.locale

    obj = Helpers.new("HTTP_ACCEPT_LANGUAGE" => "nb-NO,nb;q=0.2")
    assert_equal "nb", obj.locale

    obj = Helpers.new("HTTP_ACCEPT_LANGUAGE" => "en-us")
    assert_equal "en", obj.locale

    obj = Helpers.new("HTTP_ACCEPT_LANGUAGE" => "en-GB-oxendict")
    assert_equal "en", obj.locale

    obj = Helpers.new("HTTP_ACCEPT_LANGUAGE" => "sv-se")
    assert_equal "sv", obj.locale

    obj = Helpers.new("HTTP_ACCEPT_LANGUAGE" => "pt-BR,pt;q=0.8,en-US;q=0.6,en;q=0.4")
    assert_equal "pt-BR", obj.locale

    obj = Helpers.new("HTTP_ACCEPT_LANGUAGE" => "pt-PT,pt;q=0.8,en-US;q=0.6,en;q=0.4")
    assert_equal "pt", obj.locale

    obj = Helpers.new("HTTP_ACCEPT_LANGUAGE" => "pt-br")
    assert_equal "pt-BR", obj.locale

    obj = Helpers.new("HTTP_ACCEPT_LANGUAGE" => "pt-pt")
    assert_equal "pt", obj.locale

    obj = Helpers.new("HTTP_ACCEPT_LANGUAGE" => "pt")
    assert_equal "pt", obj.locale

    obj = Helpers.new("HTTP_ACCEPT_LANGUAGE" => "en-us; *")
    assert_equal "en", obj.locale

    obj = Helpers.new("HTTP_ACCEPT_LANGUAGE" => "en-US,en;q=0.8")
    assert_equal "en", obj.locale

    obj = Helpers.new("HTTP_ACCEPT_LANGUAGE" => "en-GB,en-US;q=0.8,en;q=0.6")
    assert_equal "en", obj.locale

    obj = Helpers.new("HTTP_ACCEPT_LANGUAGE" => "ru,en")
    assert_equal "ru", obj.locale

    obj = Helpers.new("HTTP_ACCEPT_LANGUAGE" => "lt")
    assert_equal "lt", obj.locale

    obj = Helpers.new("HTTP_ACCEPT_LANGUAGE" => "*")
    assert_equal "en", obj.locale
  end

  it "returns language name from locale" do
    obj = Helpers.new
    assert_equal "English", obj.language_name("en")
    assert_equal "Português", obj.language_name("pt")
    assert_equal "missing", obj.language_name("missing")
  end

  it "handles invalid locales" do
    obj = Helpers.new("HTTP_ACCEPT_LANGUAGE" => "*")
    obj.instance_eval do
      def session
        {locale: "xx"}
      end
    end
    assert_equal "en", obj.locale
  end

  it "uses the user selected locale" do
    obj = Helpers.new("HTTP_ACCEPT_LANGUAGE" => "en")
    obj.instance_eval do
      def session
        {locale: "es"}
      end
    end
    assert_equal "es", obj.locale
  end

  it "tests available locales" do
    obj = Helpers.new
    expected = %w[
      ar cs da de el en es fa fr gd he hi it ja
      ko lt nb nl pl pt pt-BR ru sv ta tr uk ur
      vi zh-CN zh-TW
    ]
    assert_equal expected, obj.available_locales.sort
  end

  it "tests displaying of illegal args" do
    obj = Helpers.new
    s = obj.display_args([1, 2, 3])
    assert_equal "1, 2, 3", s
    s = obj.display_args(["<html>", 12])
    assert_equal "&quot;&lt;html&gt;&quot;, 12", s
    s = obj.display_args("<html>")
    assert_equal "Invalid job payload, args must be an Array, not String", s
    s = obj.display_args(nil)
    assert_equal "Invalid job payload, args is nil", s
  end

  describe "#to_display" do
    it "falls back to to_s when inspect raises" do
      arg = Object.new
      def arg.inspect = raise("no inspect")
      def arg.to_s = "fallback value"
      assert_equal "fallback value", Helpers.new.to_display(arg)
    end

    it "returns a safe message when both inspect and to_s raise" do
      arg = Object.new
      def arg.inspect = raise("no inspect")
      def arg.to_s = raise(ArgumentError, "no to_s")
      assert_equal "Cannot display argument: [ArgumentError] no to_s", Helpers.new.to_display(arg)
    end
  end

  it "renders an arg via the to_s fallback and escapes it" do
    arg = Object.new
    def arg.inspect = raise("no inspect")
    def arg.to_s = "<danger>"
    assert_equal "&lt;danger&gt;", Helpers.new.display_args([arg])
  end

  it "query string escapes bad query input" do
    obj = Helpers.new
    assert_equal "page=B%3CH", obj.to_query_string("page" => "B<H")
  end

  it "qparams string escapes bad query input" do
    obj = Helpers.new
    obj.instance_eval do
      def params
        {"direction" => "H>B"}
      end
    end
    assert_equal "direction=H%3EB&page=B%3CH", obj.qparams("page" => "B<H")
  end

  describe "#h" do
    it "escapes HTML special characters" do
      obj = Helpers.new
      assert_equal "&lt;a&gt; &amp; &quot;x&quot; &#39;y&#39;", obj.h(%q(<a> & "x" 'y'))
    end

    it "coerces non-strings before escaping" do
      obj = Helpers.new
      assert_equal "123", obj.h(123)
    end
  end

  describe "#relative_time" do
    it "renders a time element" do
      obj = Helpers.new
      time = Time.utc(2026, 1, 2, 3, 4, 5)
      assert_match(/datetime="2026-01-02T03:04:05Z"/, obj.relative_time(time))
    end

    it "renders a placeholder for a missing time" do
      obj = Helpers.new
      assert_equal "-", obj.relative_time(nil)
    end
  end

  describe "#filter_link" do
    it "escapes the value and wraps it in a filter link by default" do
      obj = Helpers.new
      assert_equal "<a href='/retries?substr=ab%3Cc'>ab&lt;c</a>", obj.filter_link("ab<c")
    end

    it "URL encodes the value in the link" do
      obj = Helpers.new
      assert_equal "<a href='/morgue?substr=a%26b+c%2B%2B%23x'>a&amp;b c++#x</a>", obj.filter_link("a&b c++#x", "morgue")
    end

    it "returns only the escaped value when within is nil" do
      obj = Helpers.new
      assert_equal "ab&lt;c", obj.filter_link("ab<c", nil)
    end
  end

  describe "#display_tags" do
    it "escapes tag content in both the label and the filter link" do
      obj = Helpers.new
      job = Struct.new(:tags).new(["a<b"])
      result = obj.display_tags(job)
      assert_includes result, "jobtag-a&lt;b"
      assert_includes result, "substr=a%3Cb"
    end
  end

  describe "#to_query_string" do
    it "keeps safe params, drops unknown ones, and escapes values" do
      obj = Helpers.new
      qs = obj.to_query_string("page" => "2", "jid" => "abc", "direction" => "asc", "only" => "working")
      assert_equal "page=2&direction=asc&only=working", qs
    end

    it "escapes reserved characters in values" do
      obj = Helpers.new
      assert_equal "page=a+b%26c", obj.to_query_string("page" => "a b&c")
    end
  end

  describe "#format_memory" do
    it "returns in KB" do
      obj = Helpers.new
      assert_equal "<span data-nwp=\"0\">1</span> KB", obj.format_memory(1)
    end

    it "returns in MB" do
      obj = Helpers.new
      assert_equal "<span data-nwp=\"0\">97</span> MB", obj.format_memory(100_002)
    end

    it "returns in GB" do
      obj = Helpers.new
      assert_equal "<span data-nwp=\"1\">9.5</span> GB", obj.format_memory(10_000_001)
    end
  end

  it "sorts processes using the natural sort order" do
    ["a.10.2", "a.2", "busybee--10_1", "a.23", "a.10.1", "a.1", "192.168.0.10", "192.168.0.2", "2.1.1.1", "busybee-2__34"].each do |hostname|
      pdata = {"hostname" => hostname, "pid" => "123", "started_at" => Time.now.to_i}
      key = "#{hostname}:123"

      Sidekiq.redis do |conn|
        conn.sadd("processes", [key])
        conn.hset(key, "info", Sidekiq.dump_json(pdata), "busy", 0, "beat", Time.now.to_f)
      end
    end

    obj = Helpers.new

    assert obj.sorted_processes.all? { |process| assert_instance_of Sidekiq::Process, process }
    assert_equal ["2.1.1.1", "192.168.0.2", "192.168.0.10", "a.1", "a.2", "a.10.1", "a.10.2", "a.23", "busybee-2__34", "busybee--10_1"], obj.sorted_processes.map { |process| process["hostname"] }
  end

  it "sorts processes with multiple dividers correctly" do
    ["worker_critical.2", "worker_default.1", "worker_critical.1", "worker_default.2", "worker_critical.10"].each do |hostname|
      pdata = {"hostname" => hostname, "pid" => "123", "started_at" => Time.now.to_i}
      key = "#{hostname}:123"

      Sidekiq.redis do |conn|
        conn.sadd("processes", [key])
        conn.hset(key, "info", Sidekiq.dump_json(pdata), "busy", 0, "beat", Time.now.to_f)
      end
    end

    obj = Helpers.new

    assert obj.sorted_processes.all? { |process| assert_instance_of Sidekiq::Process, process }
    assert_equal ["worker_critical.1", "worker_critical.2", "worker_critical.10", "worker_default.1", "worker_default.2"], obj.sorted_processes.map { |process| process["hostname"] }
  end

  describe "#pollable?" do
    it "returns true if not the root or metrics path" do
      obj = Helpers.new({path_info: "/retries"})

      assert obj.pollable?
    end

    it "returns false if the root or metrics path" do
      obj = Helpers.new({path_info: "/metrics"})

      assert_equal false, obj.pollable?

      obj = Helpers.new({path_info: "/"})

      assert_equal false, obj.pollable?
    end
  end

  describe "#parse_yaml" do
    it "can parse locale files" do
      obj = Helpers.new
      Dir["web/locales/*.yml"].each do |path|
        ex = YAML.safe_load_file(path)
        was = obj.parse_yaml(path)
        assert_equal path, "web/locales/#{was.keys.first}.yml"
        ex.values.first.zip(was.values.first).each do |expected, got|
          assert_equal expected, got
        end
      end
    end

    it "can parse locale files when the external encoding is not UTF-8" do
      obj = Helpers.new
      previous = Encoding.default_external
      verbose = $VERBOSE
      $VERBOSE = false # setting default_external warns
      Encoding.default_external = Encoding::US_ASCII

      parsed = obj.parse_yaml("web/locales/en.yml")

      assert_equal YAML.safe_load_file("web/locales/en.yml")["en"], parsed["en"]
    ensure
      Encoding.default_external = previous
      $VERBOSE = verbose
    end
  end
end
