# encoding: UTF-8
require 'yaml'

module V6
  AUTO = '🌐 IPv6-自动检测'
  MANUAL = '🌐 IPv6-手动'
  POOL = 'IPv6-verified'
  FILE = './proxy_provider/ipv6-verified.yaml'
  URL = 'https://[2606:4700:4700::1111]/cdn-cgi/trace'
  BLOCK = {'name'=>'REJECT', 'type'=>'reject'}
  # The TLS endpoint is an IPv6 literal. A redirect or a denied HEAD also proves reachability.
  CHECK = {'enable'=>true, 'lazy'=>false, 'url'=>URL, 'expected-status'=>'200-499',
           'interval'=>300, 'timeout'=>6000}

  def self.prepare(cfg)
    groups = cfg.fetch('proxy-groups', [])
    auto, manual = [AUTO, MANUAL].map { |name| groups.find { |g| g['name'] == name } }
    return unless auto && manual
    nodes = cfg.fetch('proxies', []).reject do |p|
      p['name'] =~ /剩余|到期|重置|流量|套餐|官网|时间|邮箱|客服|公告/ ||
        %w[direct reject pass dns].include?(p['type'])
    end
    raise 'No inline proxies' if nodes.empty?
    providers = cfg['proxy-providers'] ||= {}
    raise 'Provider already configured' if providers.key?(POOL)
    # A unique provider name keeps results from an earlier subscription out.
    scan = "v6-scan-#{Time.now.to_i}-#{Process.pid}"
    providers[scan] = {'type'=>'inline', 'payload'=>Marshal.load(Marshal.dump(nodes)),
                       'health-check'=>CHECK.dup}
    providers[POOL] = {'type'=>'file', 'path'=>FILE, 'health-check'=>CHECK.dup}
    auto.replace('name'=>AUTO, 'type'=>'url-test', 'use'=>[POOL], 'url'=>URL,
                 'expected-status'=>CHECK['expected-status'], 'interval'=>300, 'empty-fallback'=>'REJECT')
    manual.replace('name'=>MANUAL, 'type'=>'select', 'use'=>[POOL], 'empty-fallback'=>'REJECT')
    scan
  end

  def self.members(nodes, reports)
    passed = {}
    reports.each do |proxy|
      state = proxy.dig('extra', URL)
      last = state && state['history']&.last
      next unless last && state['alive'] != false && last['delay'].to_i > 0
      age = Time.now - Time.new(last.fetch('time'))
      passed[proxy['name']] = true if age.between?(-5, 360)
    end
    selected = nodes.select { |node| passed[node['name']] }
    selected.empty? ? [BLOCK] : selected
  end

  def self.write(path, value)
    tmp = "#{path}.#{Process.pid}.tmp"
    File.open(tmp, 'wx', 0600) { |f| f.write(YAML.dump(value)) }
    File.rename(tmp, path)
  end

  def self.request(cfg, path)
    port = Integer(cfg.fetch('external-controller').split(':').last)
    url = "http://127.0.0.1:#{port}/#{path}"
    secret = cfg['secret'].to_s
    raise 'Invalid controller key' if secret =~ /[\r\n]/
    # Avoid exposing the controller key in process arguments or logs.
    cmd = ['curl', '-q', '--noproxy', '*', '-fs', '--max-time', '5', '-H', '@-', url]
    body = IO.popen(cmd, 'r+') do |io|
      io.puts "Authorization: Bearer #{secret}" unless secret.empty?
      io.close_write
      io.read
    end
    raise 'Controller unavailable' unless $?.success?
    YAML.safe_load(body)
  end

  def self.read_reports(cfg, scan)
    request(cfg, "providers/proxies/#{scan}").fetch('proxies')
  end

  def self.watch(cfg, scan)
    nodes = cfg['proxy-providers'][scan]['payload']
    current = [BLOCK]
    previous_error = nil
    loop do
      begin
        selected = members(nodes, read_reports(cfg, scan))
        previous_error = nil
      rescue StandardError => e
        warn "IPv6 check unavailable (#{e.class})" unless previous_error == e.class
        previous_error = e.class
        selected = [BLOCK]
      end
      return unless File.exist?('/tmp/oc-v6-generation') && File.read('/tmp/oc-v6-generation') == scan
      if current != selected
        write(FILE, {'proxies'=>selected})
        current = selected
      end
      sleep 15
    end
  end
end

if __FILE__ == $0
  path = File.expand_path(ARGV.fetch(0))
  abort 'Only run from the OpenClash temporary overwrite hook' unless File.dirname(path) == '/tmp'
  Dir.chdir('/etc/openclash')
  cfg = YAML.load_file(path)
  scan = V6.prepare(cfg)
  exit unless scan
  File.write('/tmp/oc-v6-generation', scan)
  V6.write(V6::FILE, {'proxies'=>[V6::BLOCK]})
  V6.write(path, cfg)
  Process.daemon(true, true)
  STDIN.reopen('/dev/null')
  STDOUT.reopen('/dev/null', 'w')
  STDERR.reopen('/tmp/oc-v6-status.log', 'w')
  V6.watch(cfg, scan)
end
