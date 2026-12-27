#include "inja.hpp"
#include <fstream>
#include <iostream>
#include <stdexcept>
using nlohmann::json;
#include "spray-test/prompt_cases.h"
int main(int argc,char** argv){
 try{
  if(argc==3)return check_milk_prompts(argv[1],argv[2]);
  if(argc!=2)throw std::runtime_error("prompt path required");
  std::ifstream input(argv[1]);std::string source((std::istreambuf_iterator<char>(input)),{});
  inja::Environment env;env.set_line_statement("");json actor;bool maid=true;int reads=0;
  env.add_callback("isValidActor",1,[&](inja::Arguments& a){if(a[0]->is_null())throw std::runtime_error("null actor validation");return source.find("MME.Prompt.Guidance") != std::string::npos;});
  bool globalEnabled=true,ready=true;int globalEpoch=2,actorEpoch=2;
  std::string role="source",guidance="Guidance.";bool recent=false;
  json flavors={{"empty","Empty flavor."},{"below_half","Low flavor."},{"half_to_full","Half flavor."},{"full","Full flavor."}};
  int order=0; bool controls=true;
  env.add_callback("papyrus_util",4,[&](inja::Arguments& a)->json{
   auto fn=a[0]->get<std::string>(),key=a[2]->get<std::string>();
   if(*a[1]=="player" && key=="MMEExt.Orders")return controls?1:0;
   if(a[1]->is_string() && a[1]->get<std::string>()=="none"){
    if(key=="MME.Prompt.Enabled")return globalEnabled?1:0;
    if(key=="MME.Prompt.Epoch")return globalEpoch;
    const std::string prefix="MME.Prompt.FullnessFlavor.";
    if(key.starts_with(prefix))return flavors.at(key.substr(prefix.size()));
    throw std::runtime_error("unexpected global key");
   }
   if(a[1]->get<int>()!=actor["id"].get<int>())throw std::runtime_error("wrong actor storage read");
   if(fn=="GetFloatValue"){
    ++reads;auto name=key=="MME.MilkMaid.MilkMaximum"?"max":"milk";
    return actor.contains(name)?actor[name]:*a[3];
   }
   auto context=actor["context"];
   if(fn=="GetIntValue"){
    if(key=="MME.Prompt.Ready")return ready?1:0;
    if(key=="MME.Prompt.Epoch")return actorEpoch;
    if(key=="MMEExt.Order")return order;
    if(key=="MME.Prompt.IsMaid")return maid?1:0;
    if(key=="MME.Prompt.Recent")return recent?1:0;
    auto field=key=="MME.Prompt.StateEnabled"?"enabled":key=="MME.Prompt.MilkEnabled"?"milkEnabled":"armorEnabled";
    return context.value(field,false)?1:0;
   }
   if(fn=="GetStringValue"){
    if(key=="MME.Prompt.Lore")return "Milk Maid lore.";
    if(key=="MME.Prompt.Role")return role;
    if(key=="MME.Prompt.Guidance")return guidance;
    if(key=="MME.Prompt.Soreness")return context.value("soreness",std::string{});
    auto field=key=="MME.Prompt.Name"?"name":key=="MME.Prompt.Armor"?"armor":"leak";
    return context.contains(field)?context[field]:*a[3];
   }
   throw std::runtime_error("unexpected storage function");
  });
  env.add_callback("papyrus_util",3,[&](inja::Arguments& a)->json{
   if(a[1]->get<int>()!=actor["id"].get<int>())throw std::runtime_error("wrong actor knownness read");
   if(a[0]->get<std::string>()!="HasFloatValue")throw std::runtime_error("unexpected has function");
   return actor.contains(a[2]->get<std::string>()=="MME.MilkMaid.MilkMaximum"?"max":"milk");
  });
  auto parsed=env.parse(source);
  auto reset=[&](int id){actor={{"id",id},{"milk",0.0},{"max",8.0},{"context",{{"enabled",true},{"milkEnabled",true},{"armorEnabled",true},{"name","NPC "+std::to_string(id)},{"armor","Wearing living armor."},{"leak","No tracked milk-leak effect is active."}}}};};
  auto render=[&](){return env.render(parsed,{{"actorUUID",actor["id"]},{"player",{{"UUID","player"}}},{"render_mode","full"}});};
  auto has=[](const std::string&s,const std::string&t){if(s.find(t)==std::string::npos)throw std::runtime_error("missing: "+t+"\n"+s);};
  auto lacks=[](const std::string&s,const std::string&t){if(s.find(t)!=std::string::npos)throw std::runtime_error("unexpected: "+t);};
  lacks(env.render(parsed,{{"render_mode","full"}}),"## Milk Maid Status");
  lacks(env.render(parsed,{{"render_mode","full"},{"actorUUID",nullptr}}),"## Milk Maid Status");
  reset(1);
  if(source.find("MME.Prompt.Role")!=std::string::npos){
   has(render(),"Guidance.");role="drinker";has(render(),"Guidance.");role="";lacks(render(),"Guidance.");role="source";
   ready=false;lacks(render(),"Guidance.");ready=true;actorEpoch=1;lacks(render(),"Guidance.");actorEpoch=2;
   globalEnabled=false;lacks(render(),"Guidance.");globalEnabled=true;
   guidance="Edited guidance.";has(render(),guidance);
   std::cout<<"PASS: direct breastfeeding render without Papyrus callbacks; roles/cleanup, missing/null, settings, generation and edited guidance\n";return 0;
  }
  ready=false;lacks(render(),"## Milk Maid Status");has(render(),"Wearing living armor.");
  actorEpoch=1;lacks(render(),"Wearing living armor.");actorEpoch=2;
  actor["context"]["armor"]="";lacks(render(),"MMEArmor");reset(1);ready=true;
  actorEpoch=1;lacks(render(),"## Milk Maid Status");actorEpoch=2;
  globalEnabled=false;lacks(render(),"## Milk Maid Status");globalEnabled=true;
  maid=false;recent=true;has(render(),"Milk Maid lore.");lacks(render(),"## Milk Maid Status");recent=false;lacks(render(),"Milk Maid lore.");maid=true;
  lacks(env.render(parsed,{{"actorUUID",actor["id"]},{"render_mode","full"}}),"Milk Maid duty:");
  for (auto state : {"following the player", "waiting here", "Working here"}) {
   ++order;has(render(),std::string("Milk Maid duty: ")+state);
  }
  controls=false;lacks(render(),"Milk Maid duty:");controls=true;
  order=-1;lacks(render(),"Milk Maid duty:");order=0;
  // Follow one actor through filling, milking and the first trace of milk.
  auto custom=flavors;
  for(auto& value:flavors)value="";
  actor["context"]["name"]="Hulda";
  auto checkMilk=[&](double milk,const std::string& status){
   actor["milk"]=milk;reads=0;
   auto text=render();
   const std::string prefix="Hulda's breasts ";
   auto pos=text.find(prefix);
   has(text,prefix+status);
   if(reads!=2 || text.find(prefix,pos+1)!=std::string::npos)
    throw std::runtime_error("expected one current status and one milk/capacity pair");
   lacks(text,"%");lacks(text,"leaking");lacks(text,"Decorator metadata");
  };
  const auto light="are less than half full of milk and feel light.";
  checkMilk(0,"feel light and contain no milk.");
  for(double value:{0.0001,0.24,0.8,1.6,3.99})checkMilk(value,light);
  for(double value:{4.0,7.99})checkMilk(value,"are partly filled with milk, at least halfway, with room for more.");
  for(double value:{8.0,10.0})checkMilk(value,"are full of milk and feel heavy.");
  checkMilk(0,"feel light and contain no milk.");
  checkMilk(0.24,light);lacks(render(),"heavy");
  actor["max"]=20.0;checkMilk(8.0,light);
  actor.erase("max");lacks(render(),"breasts");
  reset(1);flavors=custom;
  has(render(),"NPC 1's breasts feel light and contain no milk. Empty flavor.");
  actor["milk"]=0.24;has(render(),"feel light. Low flavor.");lacks(render(),"Empty flavor.");
  actor["milk"]=4.0;has(render(),"with room for more. Half flavor.");
  actor["milk"]=8.0;has(render(),"feel heavy. Full flavor.");
  flavors["full"]="Edited full flavor.";has(render(),"feel heavy. Edited full flavor.");
  flavors["full"]="";has(render(),"feel heavy.");lacks(render(),"Edited full flavor.");
  actor["milk"]=0.0;has(render(),"contain no milk. Empty flavor.");lacks(render(),"are full.");
  actor.erase("milk");lacks(render(),"breasts");
  actor["milk"]=0.0;actor["max"]=0.0;lacks(render(),"breasts");
  actor["max"]=8.0;actor["milk"]=-1.0;lacks(render(),"breasts");
  actor["context"]["milkEnabled"]=false;reads=0;has(render(),"Wearing living armor.");if(reads!=0)throw std::runtime_error("disabled milk read");lacks(render(),"breasts");
  actor["context"]["armorEnabled"]=false;lacks(render(),"Wearing living armor.");
  actor["context"]={{"enabled",false}};lacks(render(),"## Milk Maid Status");
  maid=false;lacks(render(),"## Milk Maid Status");maid=true;
  reset(2);has(render(),"NPC 2's breasts");lacks(render(),"NPC 1");
  actor["context"]["armor"]="";lacks(render(),"Wearing");
  actor["context"]["soreness"]="Tender test state.";has(render(),"Tender test state.");actor["context"]["leak"]="Currently leaking milk";lacks(render(),"Currently leaking milk");
  auto shortText=env.render(parsed,{{"actorUUID",2},{"render_mode","short_inline"}});if(shortText.find("## Milk Maid Status")!=std::string::npos)throw std::runtime_error("unexpected short render");
  std::cout<<"PASS: actual Inja parser/render: player/NPC isolation, threshold edges, full-to-empty freshness, unknown/disabled, two-part context, omitted leak facts and metadata\n";
 }catch(const std::exception&e){std::cerr<<e.what()<<'\n';return 1;}return 0;
}
