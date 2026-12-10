import {createHandler,publicPrompt} from "./handler.ts";
import assert from "node:assert/strict";
const t = "synthetic.test.token.value";
const req = (body: object, has = true) => new Request("https://example.test",{
  method:"POST",headers:has?{authorization:"Bearer "+t}:{},body:JSON.stringify(body),
});
Deno.test("public prompt and limits",()=>{
 const b={app:"tripmate",topic:"budget",places:["Jaipur"],days:3};
 assert.match(publicPrompt(b)??"",/Jaipur.*3 days/);
 assert.equal(publicPrompt({...b,places:["a private booking ID"]}),undefined);
 assert.equal(publicPrompt({...b,days:99}),undefined);
});
Deno.test("mandatory auth, strict body, consent and quota",async()=>{
 let calls=0;
 const d={verify:async()=>({uid:"fake",verified:true}),medimateConsent:async()=>false,quota:async()=>true,generate:async()=>{calls++;return "test";}};
 const f=createHandler(d);
 const b={app:"tripmate",topic:"budget",places:["Jaipur"]};
 assert.equal((await f(req(b,false))).status,401);
 assert.equal((await f(req({...b,text:"raw private question"}))).status,400);
 assert.equal((await f(req({app:"medimate",topic:"sleep-basics"}))).status,403);
 assert.equal((await createHandler({...d,quota:async()=>false})(req(b))).status,429);
 assert.equal(calls,0);
 assert.deepEqual(await (await f(req(b))).json(),{answer:"test"});
});