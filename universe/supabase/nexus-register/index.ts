const url=Deno.env.get("SUPABASE_URL")!;
const key=Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
const reply=(status:number,obj:object)=>new Response(JSON.stringify(obj),{status,headers:{"Content-Type":"application/json","Cache-Control":"no-store"}});
Deno.serve(async(req)=>{
 if(req.method!=="POST")return reply(405,{error:"method"});
 try{
 const raw=await req.text();if(raw.length>4096)return reply(413,{error:"size"});
 const p=JSON.parse(raw);
 if(typeof p.invite!=="string"||!/^NX-[a-f0-9]{32}$/.test(p.invite)||typeof p.alias!=="string"||!/^[a-z0-9_-]{3,24}$/.test(p.alias)||p.alias.startsWith("nexus")||typeof p.password!=="string"||p.password.length<12||p.password.length>128)return reply(400,{error:"invalid_input"});
 const hash=Array.from(new Uint8Array(await crypto.subtle.digest("SHA-256",new TextEncoder().encode(p.invite)))).map(b=>b.toString(16).padStart(2,"0")).join("");
 const headers={apikey:key,Authorization:"Bearer "+key,"Content-Type":"application/json"};
 const claim=await fetch(url+"/rest/v1/rpc/nexus_take_invitation",{method:"POST",headers,body:JSON.stringify({p_hash:hash,p_alias:p.alias})});
 if(!claim.ok)return reply(503,{error:"invite_service"});
 const rows=await claim.json();if(!Array.isArray(rows)||rows.length!==1)return reply(403,{error:"invite_invalid_or_used"});
 const email=p.alias+"@nexus.invalid";
 const result=await fetch(url+"/auth/v1/admin/users",{method:"POST",headers,body:JSON.stringify({email,password:p.password,email_confirm:true,app_metadata:{nexus_moderator:rows[0].moderator===true,nexus_pilot:true}})});
 if(!result.ok)return reply(409,{error:"account_creation_failed_invite_consumed"});
 return reply(201,{created:true,alias:p.alias});
 }catch{return reply(400,{error:"invalid_request"});}
});