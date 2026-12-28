// Use the release roster's DOM fixture against the generated overlay.
const path = require('node:path');
const fixture = require('node:fs').readFileSync(path.join(__dirname, '../test_maid_roster_page.cjs'), 'utf8');
const words = require('./translations.json');
const test = `
Object.defineProperty(Element.prototype, 'classList', {get(){return {add:name=>this.className+=' '+name}}});
function magicButtons(maid,language='en') {
  window.setRoster({session:'301',language,rows:[{player:0,token:'77:0',available:0,nearby:0,...maid}]});
  const lines=elements.rows.children[0].children[2].children;
  return lines.flatMap(line=>line.children.map(slot=>slot.firstChild));
}
for(const player of [0,1]) for(const spray of [-1,0,1]) for(const aid of [-1,0,1]) {
  for(const [kind,label,state] of [['spray',player?'Milk Magic':'Offensive Milk Magic',spray],['aid','Milk Aid',player?-1:aid]]) {
    const buttons=magicButtons({player,spray,aid});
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
const toggle=elements['combat-toggle'];
const visibilityHint='Show or hide Milk Spell controls without changing anyone’s abilities.';
const ammoHint='Use the MCM Ammo Mode. Turn off to ignore Ammo and Milk Budget for this Maid.';
const target=b=>b.textContent==='🎯';
const sample={session:'307',rows:[
 {name:'Hulda',order:'Work',player:0,spray:1,ammo:1,aid:1,silly:0,strip:1,reserve:1,reserveDefault:1,token:'56:0'},
 {name:'Player',player:1,spray:1,strip:0,token:'56:1'}]};
window.setRoster(sample);
assert.equal(toggle.hidden,false);
assert.equal(toggle.textContent,'Show Milk Spells');
assert.equal(toggle['aria-describedby'],'tooltip');
toggle.listeners.focus();
assert.equal(elements.tooltip.textContent,visibilityHint);
toggle.listeners.blur();
assert(elements.tooltip.hidden);
assert.equal(elements.rows['data-combat'],'closed');
assert.deepEqual(elements.rows.children.map(row=>row.children[2].children.map(line=>line.children.length)),[[6,3,6],[3,2]]);
const saved=new Map([['mme-dashboard-tab','market']]);
window.localStorage={getItem:key=>saved.get(key),setItem:(key,value)=>saved.set(key,value)};
const previous=calls.length;
toggle.listeners.click();
assert.equal(calls.length,previous);
assert.equal(toggle['aria-expanded'],'true');
assert.equal(elements.rows['data-combat'],'open');
assert.equal(saved.get('mme-dashboard-tab'),'market');
for(const [i,language] of ['ru','zh-CN','ko'].entries()){
 window.setRoster({...sample,language});
 assert.equal(toggle.textContent,words['Hide Milk Spells'][i]);
 toggle.listeners.mouseenter();
 assert.equal(elements.tooltip.textContent,words[visibilityHint][i]);
 toggle.listeners.mouseleave();
 assert(elements.tooltip.hidden);
 toggle.listeners.click();
 assert.equal(toggle.textContent,words['Show Milk Spells'][i]);
 toggle.listeners.click();
}
assert.equal(calls.length,previous);
function reopen(){
 const fresh={localStorage:window.localStorage};
 vm.runInNewContext(script,{window:fresh,document,Number,Math,JSON,Error});
 fresh.setRoster(sample);
}
reopen();
assert.equal(toggle.textContent,'Hide Milk Spells');
toggle.listeners.click();
reopen();
assert.equal(toggle['aria-expanded'],'false');
assert.equal(elements.rows['data-combat'],'closed');
assert(html.includes('flex-wrap:nowrap') && html.includes('#rows:not([data-combat="open"]) .combat-row{display:none}'));
console.log('PASS: compact roster, translated Milk Spell visibility and tooltip, session persistence and no gameplay dispatch');
assert(!magicButtons({player:1,spray:1,ammo:1}).some(target));
for(const ammo of [undefined,-1,2,null,'1'])assert(!magicButtons({spray:1,ammo}).some(target));
const missingToken=magicButtons({ammo:1,token:null}).find(target);
assert(missingToken.disabled);
missingToken.listeners.click();
assert(!calls.some(c=>c[0]==='action'));
for(const ammo of [0,1]){
  const buttons=magicButtons({spray:0,aid:1,ammo,reserve:1,silly:0,strip:0});
  const button=buttons.find(target);
  assert(!button.disabled);
  assert.equal(button['aria-pressed'],String(ammo===1));
  assert.equal(button['aria-label'],'Ammo: '+(ammo?'On':'Off'));
  assert.equal(button['aria-describedby'],'tooltip');
  assert(!button.listeners.contextmenu);
  button.listeners.focus();
  assert.equal(elements.tooltip.textContent,button['aria-label']+'. '+ammoHint);
  button.listeners.blur();
  assert(elements.tooltip.hidden);
  button.listeners.click();
  assert.deepEqual(calls.pop(),['action','301|77:0|ammo_'+(ammo?'off':'on')]);
  for(const other of buttons)other.listeners.click();
  assert(!calls.some(c=>c[0]==='action'));
}
window.setRoster({session:'310',rows:[{name:'Lydia',ammo:0,token:'79:0'},{name:'Hulda',ammo:1,token:'79:1'}]});
const sortedAmmo=elements.rows.children.map(row=>row.children[2].children.flatMap(line=>line.children.map(slot=>slot.firstChild)).find(target));
sortedAmmo[0].listeners.click();
assert.deepEqual(calls.pop(),['action','310|79:1|ammo_off']);
sortedAmmo[1].listeners.click();
assert.deepEqual(calls.pop(),['action','310|79:0|ammo_on']);
console.log('PASS: NPC-only Ammo, state, keyboard help, sorted actor tokens and duplicate-click guard');
const face=b=>b.textContent==='😂';
assert(!magicButtons({player:1,spray:1,aid:-1,silly:1,sillyDefault:0}).some(face));
assert(!magicButtons({spray:1,aid:1}).some(face));
for(const silly of [0,1]) for(const inherited of [0,1]){
  const button=magicButtons({spray:0,aid:0,silly,sillyDefault:inherited}).find(face);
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
const resetButton=magicButtons({spray:1,aid:1,silly:1,sillyDefault:0}).find(face);
resetPreference(resetButton);
assert.deepEqual(calls.pop(),['action','301|77:0|silly_default']);
resetButton.listeners.click();
assert(!calls.some(c=>c[0]==='action'));
const bottle=b=>b.textContent==='🍼';
assert(!magicButtons({player:1,spray:1,aid:1,silly:1,sillyDefault:1,strip:1,stripDefault:1,reserve:1,reserveDefault:1}).some(bottle));
for(const reserve of [undefined,-1,2,null,'1'])assert(!magicButtons({spray:1,aid:1,silly:0,sillyDefault:0,strip:1,stripDefault:0,reserve,reserveDefault:1}).some(bottle));
for(const reserve of [0,1])for(const inherited of [0,1]){
  const buttons=magicButtons({spray:0,aid:1,silly:1,sillyDefault:1-inherited,strip:0,stripDefault:1-inherited,reserve,reserveDefault:inherited});
  const button=buttons.find(bottle);
  assert(!button.disabled);
  assert.equal(button['aria-pressed'],String(reserve===1));
  assert.equal(button['aria-label'],'Emergency Milk Reserves: '+(reserve?'On':'Off')+' ('+(inherited?'MCM default':'Preference')+')');
  button.listeners.mouseenter();
  assert(elements.tooltip.textContent.includes('one bottle of ordinary milk per fight'));
  assert(elements.tooltip.textContent.includes('temporarily'));
  assert.equal(elements.tooltip.textContent.includes('Right-click'),!inherited);
  if(inherited){
    resetPreference(button);
    assert(!calls.some(c=>c[0]==='action'));
  }
  button.listeners.click();
  assert.deepEqual(calls.pop(),['action','301|77:0|reserve_'+(reserve?'off':'on')]);
  resetPreference(button);
  for(const other of buttons)other.listeners.click();
  assert(!calls.some(c=>c[0]==='action'));
  resetPreference(magicButtons({spray:1,aid:1,silly:0,sillyDefault:1,strip:1,stripDefault:1,reserve,reserveDefault:0}).find(bottle));
  assert.deepEqual(calls.pop(),['action','301|77:0|reserve_default']);
}
const armorIcons=['🛡️','👕','👙'];
const shirt=b=>armorIcons.includes(b.textContent);
for(const player of [0,1]){
  for(const strip of [undefined,-1,3,'0',null])assert(!magicButtons({player,spray:0,aid:0,silly:0,sillyDefault:1,strip}).some(shirt));
  for(const strip of [0,1,2])for(const inherited of [0,1]){
    const buttons=magicButtons({player,spray:0,aid:0,silly:0,sillyDefault:1,strip,stripDefault:inherited});
    const button=buttons.find(shirt);
    assert(!button.disabled);
    assert.equal(button.textContent,armorIcons[strip]);
    assert.equal(button['aria-label'],'Body Armor: '+['Keep On','Off While Casting','Off While Equipped'][strip]+' ('+(inherited?'MCM default':'Preference')+')');
    button.listeners.mouseenter();
    assert(elements.tooltip.textContent.includes('Locked gear still blocks casting.'));
    assert.equal(elements.tooltip.textContent.includes('Right-click'),!inherited);
    assert.equal(elements.tooltip.textContent.includes('Compatible milking gear'),strip===2);
    if(inherited){
      resetPreference(button);
      assert(!calls.some(c=>c[0]==='action'));
    }
    button.listeners.click();
    assert.deepEqual(calls.pop(),['action','301|77:0|strip_'+['on','equipped','off'][strip]]);
    resetPreference(button);
    for(const other of buttons)other.listeners.click();
    assert(!calls.some(c=>c[0]==='action'));
    resetPreference(magicButtons({player,spray:1,aid:1,silly:1,sillyDefault:0,strip,stripDefault:0}).find(shirt));
    assert.deepEqual(calls.pop(),['action','301|77:0|strip_default']);
  }
}
window.setRoster({session:'302',rows:[{player:1,strip:1,token:'78:0'},{player:0,strip:0,token:'78:1'}]});
const shirts=elements.rows.children.map(row=>row.children[2].children.flatMap(line=>line.children.map(slot=>slot.firstChild)).find(shirt));
assert.equal(shirts[0].textContent,'👕');
assert.equal(shirts[1].textContent,'🛡️');
shirts[1].listeners.click();
assert.deepEqual(calls.pop(),['action','302|78:1|strip_on']);
for(const [i,language] of ['ru','zh-CN','ko'].entries())for(const strip of [0,1,2]){
  const buttons=magicButtons({spray:1,aid:1,silly:0,sillyDefault:0,strip,stripDefault:0,reserve:1,reserveDefault:0,ammo:1},language);
  const ammoButton=buttons.find(target);
  assert.equal(ammoButton['aria-label'],words.Ammo[i]+': '+words.On[i]);
  ammoButton.listeners.mouseenter();
  assert.equal(elements.tooltip.textContent,ammoButton['aria-label']+'. '+words[ammoHint][i]);
  const reserveButton=buttons.find(bottle);
  assert(!reserveButton['aria-label'].includes('Emergency Milk Reserves'));
  reserveButton.listeners.mouseenter();
  assert(elements.tooltip.textContent && !elements.tooltip.textContent.includes('When dry') && !elements.tooltip.textContent.includes('Right-click'));
  const armorButton=buttons.find(shirt);
  assert(!armorButton['aria-label'].includes('Body Armor'));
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
console.log('PASS: Milk Magic roles, Emergency Milk Reserves, Silly Mode, per-character armor, resets, translations, remote access and single dispatch');
`;
require('node:vm').runInNewContext(fixture+'\n'+test, {require,process,console,words});
