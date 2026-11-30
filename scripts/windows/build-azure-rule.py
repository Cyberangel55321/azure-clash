import argparse
import copy
import sys

import yaml

ANTIGRAVITY_RULES = [
    'DOMAIN-SUFFIX,antigravity.google,Antigravity',
    'DOMAIN-SUFFIX,antigravity.google.com,Antigravity',
    'DOMAIN-SUFFIX,antigravity.googleapis.com,Antigravity',
    'DOMAIN-SUFFIX,antigravity-unleash.goog,Antigravity',
    'DOMAIN-SUFFIX,aicode.googleapis.com,Antigravity',
    'DOMAIN-SUFFIX,businessaicode.googleapis.com,Antigravity',
    'DOMAIN-SUFFIX,cloudcode-pa.googleapis.com,Antigravity',
    'DOMAIN-SUFFIX,daily-cloudcode-pa.googleapis.com,Antigravity',
    'DOMAIN-SUFFIX,feedback-pa.googleapis.com,Antigravity',
    'DOMAIN-SUFFIX,firebaselogging-pa.googleapis.com,Antigravity',
    'DOMAIN-SUFFIX,generativelanguage.googleapis.com,Antigravity',
    'DOMAIN-SUFFIX,accounts.google.com,Antigravity',
    'DOMAIN-SUFFIX,oauth2.googleapis.com,Antigravity',
    'DOMAIN-SUFFIX,www.googleapis.com,Antigravity',
    'DOMAIN-SUFFIX,storage.googleapis.com,Antigravity',
    'DOMAIN-SUFFIX,safebrowsing.googleapis.com,Antigravity',
    'DOMAIN-SUFFIX,play.googleapis.com,Antigravity',
    'DOMAIN-SUFFIX,chromewebstore.google.com,Antigravity',
    'DOMAIN-SUFFIX,recaptcha.net,Antigravity',
    'DOMAIN-SUFFIX,gstatic.com,Antigravity',
    'DOMAIN-SUFFIX,googleusercontent.com,Antigravity',
]

DIRECT_FIRST = {'🎬 哔哩哔哩', '🌏 微软服务', '🍎 苹果服务'}
AUTO_GROUPS = {'♻️ 自动选择', '⚙️ 故障转移'}


def build_config(source, relay_name='Azure-JP', antigravity_index=3, mixed_port=7897):
    data = copy.deepcopy(source)
    data['mixed-port'] = mixed_port
    data['mode'] = 'rule'
    data['proxies'] = [{
        'name': relay_name,
        'type': 'socks5',
        'server': '127.0.0.1',
        'port': 1081,
        'udp': False,
    }]

    groups = []
    for source_group in data.get('proxy-groups') or []:
        group = copy.deepcopy(source_group)
        name = group.get('name')
        if name == '🎯 全球直连':
            group['proxies'] = ['DIRECT']
        elif name == '⛔ Reject':
            group['proxies'] = ['REJECT']
        elif name in AUTO_GROUPS:
            group['proxies'] = [relay_name]
        elif name in DIRECT_FIRST:
            group['proxies'] = ['DIRECT', relay_name]
        elif name == '🔰 节点选择':
            group['proxies'] = [relay_name, 'DIRECT']
        else:
            group['proxies'] = [relay_name, 'DIRECT']
        groups.append(group)

    groups = [group for group in groups if group.get('name') != 'Antigravity']
    groups.insert(antigravity_index, {
        'name': 'Antigravity',
        'type': 'select',
        'proxies': [relay_name],
    })
    data['proxy-groups'] = groups

    original_rules = [
        rule for rule in (data.get('rules') or [])
        if 'antigravity' not in str(rule).lower()
    ]
    data['rules'] = ANTIGRAVITY_RULES + original_rules
    return data


def main():
    parser = argparse.ArgumentParser(description='Clone provider rules and map egress to one relay node.')
    parser.add_argument('--source', required=True, help='Your provider subscription YAML')
    parser.add_argument('--output', required=True, help='Generated Azure rule YAML')
    parser.add_argument('--relay-name', default='Azure-JP', help='Relay proxy name')
    parser.add_argument('--mixed-port', type=int, default=7897)
    args = parser.parse_args()

    with open(args.source, encoding='utf-8') as handle:
        source = yaml.safe_load(handle)
    data = build_config(source, args.relay_name, 3, args.mixed_port)
    with open(args.output, 'w', encoding='utf-8') as handle:
        yaml.safe_dump(data, handle, allow_unicode=True, sort_keys=False, default_flow_style=False, width=10000)

    print('OUT', args.output)
    print('proxies', len(data['proxies']))
    print('groups', len(data['proxy-groups']))
    print('rules', len(data['rules']))
    print('antigravity_index', next(i for i, g in enumerate(data['proxy-groups']) if g.get('name') == 'Antigravity'))
    return 0


if __name__ == '__main__':
    sys.exit(main())