// Exercise the bundled offline guide with mock clipboard and download APIs.
const assert = require('node:assert/strict');
const fs = require('node:fs');
const vm = require('node:vm');
const html = fs.readFileSync('dist/Start.html', 'utf8');
const nodes = {};
let clipboard, deny = false, file, name;
for (const m of html.matchAll(/id="([^"]+)"/g)) nodes[m[1]]={};
for (const m of html.matchAll(/<textarea [^>]*id="([^"]+)"[^>]*>([\s\S]*?)<\/textarea>/g)) {
  const el=nodes[m[1]];
  el.value=m[2].replaceAll('&lt;', '<').replaceAll('&gt;', '>').replaceAll('&amp;', '&');
  el.focus=()=>{};
  el.select=()=>{ el.selected=true; };
}
const env={
  navigator:{clipboard:{async writeText(s){ if (deny) throw Error('offline'); clipboard=s; }}},
  document:{getElementById:k=>nodes[k],body:{appendChild(){}},
    createElement:()=>({click(){name=this.download;},remove(){}})},
  Blob, URL:{createObjectURL(blob){file=blob;return 'blob:local';},revokeObjectURL(){}},
  setTimeout(fn){fn();}
};
vm.runInNewContext(html.match(/<script>([\s\S]*?)<\/script>/)[1],env);
(async()=>{
  for(const [key,target,manual] of [['copy','recipe','manual'],['extend','extendText','extendManual'],['upgrade','upgradeText','upgradeManual']]){
    deny=false;
    await nodes[key].onclick();
    assert.ok(clipboard.length>400);
    assert.equal(clipboard,nodes[target].value);
    deny=true;
    await nodes[key].onclick();
    assert.ok(nodes[manual].open && nodes[target].selected);
  }
  nodes.download.onclick();
  assert.equal(name,'cloud-setup.md');
  assert.equal(await file.text(),nodes.recipe.value);
  console.log('PASS setup, upgrade, optional permissions, denied clipboard fallback and download');
})().catch(err=>{console.error(err);process.exitCode=1;});
