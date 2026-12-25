// Use the release roster's DOM fixture against the generated overlay.
const path = require('node:path');
const fixture = require('node:fs').readFileSync(path.join(__dirname, '../test_maid_roster_page.cjs'), 'utf8');
const test = `
Object.defineProperty(Element.prototype, 'classList', {get(){return {add:name=>this.className+=' '+name}}});
function magicButtons(player,spray,aid,language) {
  window.setRoster({session:'301',language,rows:[{player,spray,aid,token:'77:0',available:0,nearby:0}]});
  return elements.rows.children[0].children[2].firstChild.children.map(slot=>slot.firstChild);
}
for(const player of [0,1]) for(const spray of [-1,0,1]) for(const aid of [-1,0,1]) {
  for(const [kind,label,state] of [['spray',player?'Milk Magic':'Milk Spray',spray],['aid','Milk Aid',player?-1:aid]]) {
    const buttons=magicButtons(player,spray,aid);
    const button=buttons.find(b=>b['aria-label'].startsWith(label));
    if(state===-1){assert(!button);continue}
    assert(!button.disabled);
    assert.equal(button['aria-pressed'],String(state===1));
    if(kind==='aid'){
      assert(button.className.includes('milk-aid'));
      assert.equal(button.textContent,'✚');
    }
    button.listeners.click();
    assert.deepEqual(calls.pop(),['action','301|77:0|'+kind+'_'+(state?'off':'on')]);
    for(const other of buttons)other.listeners.click();
    assert(!calls.some(c=>c[0]==='action'));
  }
}
for (const language of ['ru','zh-CN','ko']){
  const aidButton=magicButtons(0,1,1,language).find(b=>b.textContent==='✚');
  assert(!aidButton['aria-label'].includes('Milk Aid'));
  aidButton.listeners.mouseenter();
  assert(elements.tooltip.textContent && !elements.tooltip.textContent.includes('Forget'));
}
console.log('PASS: Milk Magic roles, translations, unavailable actors, remote access and single dispatch');
`;
require('node:vm').runInNewContext(fixture+'\n'+test, {require,process,console});
