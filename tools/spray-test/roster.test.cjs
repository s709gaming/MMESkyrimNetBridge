// Use the release roster's DOM fixture against the generated overlay.
const path = require('node:path');
const fixture = require('node:fs').readFileSync(path.join(__dirname, '../test_maid_roster_page.cjs'), 'utf8');
const test = `
Object.defineProperty(Element.prototype, 'classList', {get(){return {add:name=>this.className+=' '+name}}});
function magicButtons(player,spray,aid,language,silly,sillyDefault,strip) {
  window.setRoster({session:'301',language,rows:[{player,spray,aid,silly,sillyDefault,strip,token:'77:0',available:0,nearby:0}]});
  return elements.rows.children[0].children[2].firstChild.children.map(slot=>slot.firstChild);
}
for(const player of [0,1]) for(const spray of [-1,0,1]) for(const aid of [-1,0,1]) {
  for(const [kind,label,state] of [['spray',player?'Milk Magic':'Milk Spray',spray],['aid','Milk Aid',player?-1:aid]]) {
    const buttons=magicButtons(player,spray,aid);
    const button=buttons.find(b=>b['aria-label'].startsWith(label));
    if(state===-1){assert(!button);continue}
    assert(!button.disabled);
    assert.equal(button['aria-pressed'],String(state===1));
    button.listeners.mouseenter();
    assert.equal(elements.tooltip.textContent.includes('Combat followers only.'),!player&&kind==='spray');
    assert.equal(button['aria-label'].includes('Preference'),!player);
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
function resetPreference(button) {
  let prevented=false;
  button.listeners.contextmenu({preventDefault:()=>{prevented=true}});
  assert(prevented);
}
const face=b=>b.textContent==='😂';
assert(!magicButtons(1,1,-1,'en',1,0).some(face));
assert(!magicButtons(0,1,1,'en').some(face));
for(const silly of [0,1]) for(const inherited of [0,1]){
  const button=magicButtons(0,0,0,'en',silly,inherited).find(face);
  assert(!button.disabled);
  assert.equal(button['aria-pressed'],String(silly===1));
  assert.equal(button['aria-label'].includes('MCM default'),inherited===1);
  button.listeners.mouseenter();
  assert(elements.tooltip.textContent.includes('Combat followers attack and heal.'));
  assert(elements.tooltip.textContent.includes('Peaceful followers only heal with ✚ on.'));
  assert(!elements.tooltip.textContent.includes('Combat followers only.'));
  assert.equal(elements.tooltip.textContent.includes('Right-click'),inherited===0);
  if(inherited){
    resetPreference(button);
    assert(!calls.some(c=>c[0]==='action'));
  }
  button.listeners.click();
  assert.deepEqual(calls.pop(),['action','301|77:0|silly_'+(silly?'off':'on')]);
  resetPreference(button);
  assert(!calls.some(c=>c[0]==='action'));
}
const resetButton=magicButtons(0,1,1,'en',1,0).find(face);
resetPreference(resetButton);
assert.deepEqual(calls.pop(),['action','301|77:0|silly_default']);
resetButton.listeners.click();
assert(!calls.some(c=>c[0]==='action'));
const shirt=b=>b.textContent==='👕';
for(const player of [0,1]){
  for(const missing of [undefined,-1,'0',null])assert(!magicButtons(player,0,0,'en',0,1,missing).some(shirt));
  for(const strip of [0,1]){
    const buttons=magicButtons(player,0,0,'en',0,1,strip);
    const button=buttons.find(shirt);
    assert(!button.disabled);
    assert.equal(button['aria-pressed'],String(strip===1));
    assert.equal(button['aria-label'],'Remove Body Armor: '+(strip?'On':'Off'));
    button.listeners.mouseenter();
    assert(elements.tooltip.textContent.includes('Locked gear still blocks casting.'));
    assert.equal(elements.tooltip.textContent.includes('Right-click'),strip===0);
    if(strip){
      resetPreference(button);
      assert(!calls.some(c=>c[0]==='action'));
    }
    button.listeners.click();
    assert.deepEqual(calls.pop(),['action','301|77:0|strip_'+(strip?'off':'on')]);
    resetPreference(button);
    for(const other of buttons)other.listeners.click();
    assert(!calls.some(c=>c[0]==='action'));
  }
  resetPreference(magicButtons(player,1,1,'en',1,0,0).find(shirt));
  assert.deepEqual(calls.pop(),['action','301|77:0|strip_default']);
}
window.setRoster({session:'302',rows:[{player:1,strip:1,token:'78:0'},{player:0,strip:0,token:'78:1'}]});
const shirts=elements.rows.children.map(row=>row.children[2].firstChild.children.map(slot=>slot.firstChild).find(shirt));
assert.equal(shirts[0]['aria-pressed'],'true');
assert.equal(shirts[1]['aria-pressed'],'false');
shirts[1].listeners.click();
assert.deepEqual(calls.pop(),['action','302|78:1|strip_on']);
for (const language of ['ru','zh-CN','ko']){
  const buttons=magicButtons(0,1,1,language,0,0,0);
  const armorButton=buttons.find(shirt);
  assert(!armorButton['aria-label'].includes('Remove Body Armor'));
  armorButton.listeners.mouseenter();
  assert(elements.tooltip.textContent && !elements.tooltip.textContent.includes('Locked gear'));
  const sillyButton=buttons.find(face);
  assert(!sillyButton['aria-label'].includes('Silly Mode'));
  sillyButton.listeners.mouseenter();
  assert(elements.tooltip.textContent.includes('✚') && !elements.tooltip.textContent.includes('Right-click'));
  const aidButton=buttons.find(b=>b.textContent==='✚');
  assert(!aidButton['aria-label'].includes('Milk Aid'));
  aidButton.listeners.mouseenter();
  assert(elements.tooltip.textContent && !elements.tooltip.textContent.includes('Forget'));
}
console.log('PASS: Milk Magic roles, Silly Mode, per-character armor, resets, translations, remote access and single dispatch');
`;
require('node:vm').runInNewContext(fixture+'\n'+test, {require,process,console});
