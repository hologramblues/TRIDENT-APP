const fs=require('fs'),vm=require('vm'),assert=require('assert');
const html=fs.readFileSync(require('path').join(__dirname,'../enigma-remote.html'),'utf8');
const script=html.match(/<script>([\s\S]*?)<\/script>/)[1];new vm.Script(script);
const data=new Map(),messages=[];
const habillages=JSON.parse(script.match(/const OR_HABILLAGES=(\[[^;]+\]);/)[1]);
const ctx=vm.createContext({console,Map,Set,Date,Math,JSON,Error,SyntaxError,setTimeout,clearTimeout,
 window:{}, OR_HABILLAGES:habillages, $:()=>null,localStorage:{getItem:k=>data.get(k)||null,setItem:(k,v)=>data.set(k,v)},NATIVE:true,
 native:(cmd,p)=>{if(cmd==="apiCall")messages.push({cmd,...p});},orRenderFile:()=>{},orCount:()=>{},show:()=>{},orParse:()=>{},orProfil:()=>null});
vm.runInContext(script.slice(script.indexOf('const orStore='),script.indexOf('/* ---------- écran saisie ---------- */')),ctx);
async function run(){
 assert.equal(vm.runInContext('window.oracleReceive({id:"one",text:"été & A+B, <script>",source:"subvox"})',ctx),true);
 assert.equal(messages.length,1);assert.equal(messages[0].maxTokens,8000);
 assert.equal(vm.runInContext('orStore.seance[0].text',ctx),'été & A+B, <script>');
 vm.runInContext('window.oracleReceive({id:"one",text:"été & A+B, <script>"})',ctx);assert.equal(messages.length,1);
 assert.equal(vm.runInContext('window.oracleReceive({text:"  "})',ctx),false);
 const result={ouverture:'Bonjour',corps:'Votre départ',chute:'Un nouveau départ',indications:['ENVIE PARTIR','PEUR DE PERDRE','CHOISIR SOI']};
 ctx.reply=JSON.stringify(result);ctx.requestId=messages[0].id;
 vm.runInContext('const req=OR_REQUESTS.get(requestId);clearTimeout(req.timer);OR_REQUESTS.delete(requestId);req.resolve(reply)',ctx);
 await new Promise(r=>setImmediate(r));
 assert.equal(vm.runInContext('orStore.seance[0].script',ctx),'Bonjour\n\nVotre départ\n\nUn nouveau départ');
 assert.throws(()=>vm.runInContext('orReadingJSON("{}")',ctx));
 vm.runInContext('window.oracleReceive({id:"two",text:"voyage"})',ctx);
 ctx.requestId=messages[1].id;
 vm.runInContext('orStore.seance=[];const req2=OR_REQUESTS.get(requestId);clearTimeout(req2.timer);req2.resolve(reply)',ctx);
 await new Promise(r=>setImmediate(r));assert.equal(vm.runInContext('orStore.seance.length',ctx),0);
 vm.runInContext('window.oracleReceive({id:"three",text:"maison"})',ctx);ctx.requestId=messages[2].id;
 vm.runInContext('const req3=OR_REQUESTS.get(requestId);clearTimeout(req3.timer);req3.reject(new Error("hors réseau"))',ctx);
 await new Promise(r=>setImmediate(r));assert.equal(vm.runInContext('orStore.seance[0].text',ctx),'maison');
 assert.equal(vm.runInContext('orStore.seance[0].readingStatus',ctx),'hors réseau');
 console.log('OK : syntaxe du hub, texte libre intact, dédoublonnage par ID, entrée vide, génération, JSON invalide, suppression pendant appel, repli erreur.');
}run().catch(e=>{console.error(e);process.exitCode=1});
