import importlib.util
from pathlib import Path

import yaml

ROOT = Path(__file__).resolve().parents[1]
MODULE_PATH = ROOT / 'scripts' / 'windows' / 'build-azure-rule.py'
SAMPLE = ROOT / 'examples' / 'sample-provider.yaml'

spec = importlib.util.spec_from_file_location('build_azure_rule', MODULE_PATH)
module = importlib.util.module_from_spec(spec)
spec.loader.exec_module(module)


def test_build_config():
    with SAMPLE.open(encoding='utf-8') as handle:
        source = yaml.safe_load(handle)

    result = module.build_config(source, relay_name='Azure-JP')

    assert len(result['proxies']) == 1
    assert result['proxies'][0]['name'] == 'Azure-JP'
    assert len(result['proxy-groups']) == len(source['proxy-groups']) + 1
    assert result['proxy-groups'][3]['name'] == 'Antigravity'
    assert result['proxy-groups'][3]['proxies'] == ['Azure-JP']
    assert result['rules'][0].startswith('DOMAIN-SUFFIX,antigravity.google')
    assert len(result['rules']) == len(source['rules']) + len(module.ANTIGRAVITY_RULES)

    names = {group['name'] for group in result['proxy-groups']}
    assert '🔰 节点选择' in names
    assert '🎯 全球直连' in names
    assert '🐟 漏网之鱼' in names
    assert 'Example-A' not in {proxy['name'] for proxy in result['proxies']}
