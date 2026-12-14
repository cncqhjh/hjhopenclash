# encoding: UTF-8
require './openclash/ipv6_groups'

names = ['美国03', 'V6-超时', 'IPv6-未测', '香港01', '邮箱📤-说明', '套餐重置', '失效']
nodes = names.map { |n| {'name'=>n, 'type'=>'anytls'} }
groups = [V6::AUTO, V6::MANUAL, '其他'].map { |n| {'name'=>n, 'proxies'=>names, 'include-all'=>true} }
cfg = {'proxies'=>nodes, 'proxy-groups'=>groups, 'rules'=>['MATCH,其他']}
before = Marshal.load(Marshal.dump(cfg))
scan = V6.prepare(cfg)
raise unless cfg['proxies'] == before['proxies'] && cfg['rules'] == before['rules'] && groups.last == before['proxy-groups'].last
raise unless groups.first(2).all? { |g| g['use'] == [V6::POOL] && !g.key?('proxies') && !g.key?('include-all') }
raise unless groups.first(2).map { |g| g['type'] } == %w[url-test select]
payload = cfg['proxy-providers'][scan]['payload']
raise unless payload.map { |p| p['name'] } == names.values_at(0,1,2,3,6)

def report(name, delay, age=0, url=V6::URL)
  state = {'alive'=>true, 'history'=>[{'time'=>(Time.now - age).utc.strftime('%FT%TZ'), 'delay'=>delay}]}
  {'name'=>name, 'alive'=>true, 'extra'=>{url=>state}}
end

results = [report('美国03', 210), report('V6-超时', 0), report('香港01', 86, 0, 'https://example.org'),
           report('失效', 123, 600), report('邮箱📤-说明', 100), report('未知', 88)]
raise unless V6.members(payload, results) == [nodes.first]
results[0]['extra'][V6::URL]['alive'] = false
raise unless V6.members(payload, results) == [V6::BLOCK]
raise unless V6.members(payload, []) == [V6::BLOCK]
raise unless V6.members(payload, [report('香港01', 121)]) == [nodes[3]]
raise if V6.prepare({'proxy-groups'=>[groups.last]})
puts 'IPV6_RUNTIME_OK'
