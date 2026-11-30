// Example: put Antigravity at index 3 and avoid duplicate rules.
function main(config, profileName) {
  const groups = config["proxy-groups"] || [];
  const mainGroup = groups.find(g => g.name === "🔰 节点选择");
  if (!mainGroup) return config;

  const GROUP = "Antigravity";
  const existingIndex = groups.findIndex(g => g.name === GROUP);
  let antigravity;

  if (existingIndex >= 0) {
    antigravity = groups[existingIndex];
    groups.splice(existingIndex, 1);
  } else {
    const proxies = (mainGroup.proxies || []).filter(p =>
      typeof p === "string" &&
      p !== "🎯 全球直连" &&
      p !== "🔰 节点选择" &&
      !p.includes("剩余流量") &&
      !p.includes("距离下次重置") &&
      !p.includes("套餐到期") &&
      !p.includes("导航页")
    );
    antigravity = { name: GROUP, type: "select", proxies: proxies };
  }

  groups.splice(Math.min(3, groups.length), 0, antigravity);

  const rules = [
    "DOMAIN-SUFFIX,antigravity.google,Antigravity",
    "DOMAIN-SUFFIX,antigravity.googleapis.com,Antigravity",
    "DOMAIN-SUFFIX,cloudcode-pa.googleapis.com,Antigravity",
    "DOMAIN-SUFFIX,generativelanguage.googleapis.com,Antigravity",
    "DOMAIN-SUFFIX,accounts.google.com,Antigravity",
    "DOMAIN-SUFFIX,oauth2.googleapis.com,Antigravity",
    "DOMAIN-SUFFIX,www.googleapis.com,Antigravity",
    "DOMAIN-SUFFIX,gstatic.com,Antigravity",
    "DOMAIN-SUFFIX,googleusercontent.com,Antigravity"
  ];

  const hasAntigravity = (config.rules || []).some(rule =>
    typeof rule === "string" && rule.toLowerCase().includes("antigravity")
  );
  if (!hasAntigravity) {
    config.rules = rules.concat(config.rules || []);
  }

  return config;
}
