const fs=require('fs'),vm=require('vm'),assert=require('assert');
const path=require('path');
const source=fs.readFileSync(path.join(__dirname,'../enigma-remote.html'),'utf8');
const script=source.match(/<script>([\s\S]*?)<\/script>/)[1];new vm.Script(script);
const events=[],classes={add(){},remove(){},toggle(){}},node={classList:classes};let stopped=0;
const ctx=vm.createContext({S:{screen:'fallback'},NATIVE:true,native:cmd=>events.push(cmd),stopVoice:()=>stopped++,store:{opts:{guide:false}},PERF_IDS:[],document:{body:node},$:()=>node,$$:()=>[node]});
vm.runInContext(script.slice(script.indexOf('function show(id){'),script.indexOf('$("#homeBtn").onclick')),ctx);
vm.runInContext('show("home")',ctx);
assert.equal(stopped,1);assert.equal(ctx.S.screen,'home');assert.deepEqual(events,['openPreparation']);
const nav=script.slice(script.indexOf('function hubNavigate(t){'),script.indexOf('/* ---------- grille catégories'));
let target=null;Object.assign(ctx,{OR_HABILLAGES:['tarot'],OR:{habillage:'tarot'},window:{},openOracle:()=>target='oracle',show:x=>target=x,openGrid:()=>target='binary',openAnagGrid:()=>target='anagram',openDobGrid:()=>target='dob',openCardGrid:()=>target='card',openCsc:()=>target='csc',startPin:()=>target='pin',updBin:()=>{},$$:()=>[]});
vm.runInContext(nav,ctx);
for(const id of ['oracle','binary','prenoms','pin','csc','card','anagram','dob','settings','lists']){
 target=null;assert.equal(ctx.window.hubOpen({target:id,oracleStyle:'tarot'}),true);assert(target,id);
}
assert.equal(ctx.window.hubOpen({target:'not-a-routine'}),false);
assert.equal(ctx.OR.habillage,'tarot');
console.log('OK : retour accueil nettoie micro/état, 10 destinations natives, destination invalide rejetée, habillage appliqué.');
