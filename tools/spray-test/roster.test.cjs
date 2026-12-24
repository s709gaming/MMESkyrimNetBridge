// Use the release roster's DOM fixture against the generated overlay.
const path = require('node:path');
const fixture = require('node:fs').readFileSync(path.join(__dirname, '../test_maid_roster_page.cjs'), 'utf8');
const test = `
Object.defineProperty(Element.prototype, 'classList', {get(){return {add:name=>this.className+=' '+name}}});
for(const player of [0,1]) for(const spray of [-1,0,1]) {
  window.setRoster({session:'301', rows:[{player, spray, token:'77:0', available:0, nearby:0}]});
  const button=elements.rows.children[0].children[2].firstChild.children
    .map(slot=>slot.firstChild).find(b=>b['aria-label'].startsWith('Milk Spray'));
  if(spray===-1){assert(!button); continue}
  assert(!button.disabled);
  assert.equal(button['aria-pressed'],String(spray===1));
  button.listeners.click();
  assert.deepEqual(calls.pop(),['action','301|77:0|spray_'+(spray?'off':'on')]);
  button.listeners.click();
  assert(!calls.some(c=>c[0]==='action'));
}
console.log('PASS: both Milk Spray buttons, unavailable actors, remote access and single dispatch');
`;
require('node:vm').runInNewContext(fixture+'\n'+test, {require,process,console});
