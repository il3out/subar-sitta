// stand-in for vendor/supabase.js: one player (Sirhan), one open round, upserts merge like update-06
window.__db={picks:{},upserts:[],gate:null};window.__auth=null;
const now=Date.now(),fx=[["ARS","CHE"],["LIV","MCI"],["TOT","MUN"],["NEW","AVL"],["BHA","BRE"],["CRY","FUL"]].map(([h,a],i)=>({id:"f"+(i+1),h,a,ko:new Date(now+864e5).toISOString()}));
const ROUND={id:"r7",n:7,deadline:new Date(now+864e5).toISOString(),locked:false,first_goal:null,fixtures:fx,settled_at:null};
function B(table){const st={table,op:"select",args:null,head:false};const b={
  select(c,o){if(st.op==="select"&&o?.head)st.head=true;return b},eq(){return b},order(){return b},limit(){return b},range(){return b},
  maybeSingle(){st.one=true;return b},single(){st.one=true;return b},update(){st.op="update";return b},insert(){st.op="insert";return b},
  upsert(row){st.op="upsert";st.args=row;return b},
  then(res,rej){return run(st).then(res,rej)}};return b}
async function run(st){const D=window.__db;
  if(st.table==="league")return{data:{season:2026,current_round:"r7",auto:true}};
  if(st.table==="rounds")return{data:[ROUND]};
  if(st.table==="players")return st.head?{count:1}:{data:{id:"u1",nick:"Sirhan",is_admin:false}};
  if(st.table==="pick_status")return st.head?{count:0}:{data:[]};
  if(st.table==="picks"&&st.op==="select")return{data:Object.values(D.picks)};
  if(st.table==="picks"&&st.op==="upsert"){D.upserts.push(JSON.parse(JSON.stringify(st.args)));if(D.gate)await D.gate;
    const k=st.args.round_id,o=D.picks[k];const row={user_id:"u1",round_id:k,s:{...(o?.s||{}),...st.args.s},gg:st.args.gg??o?.gg??null,at:new Date().toISOString()};
    D.picks[k]=row;return{data:row}}
  return{data:null}}
window.supabase={createClient:()=>({
  auth:{onAuthStateChange(cb){window.__auth=cb;setTimeout(()=>cb("INITIAL_SESSION",{user:{id:"u1"}}),0)}},
  from:B,rpc:()=>B("rpc"),channel:()=>{const c={on:()=>c,subscribe:()=>c};return c}})};
