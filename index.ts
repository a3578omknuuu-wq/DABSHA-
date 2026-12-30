import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
Deno.serve(async (req) => {
  if(req.method!=="POST") return new Response("Method not allowed",{status:405});
  const url=Deno.env.get("SUPABASE_URL")!, anon=Deno.env.get("SUPABASE_ANON_KEY")!, service=Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
  const authHeader=req.headers.get("Authorization")||"";
  const userClient=createClient(url,anon,{global:{headers:{Authorization:authHeader}}});
  const {data:{user}}=await userClient.auth.getUser();
  if(!user) return Response.json({error:"Unauthorized"},{status:401});
  const admin=createClient(url,service);
  const {data:profile}=await admin.from("profiles").select("role").eq("id",user.id).single();
  if(profile?.role!=="admin") return Response.json({error:"Forbidden"},{status:403});
  const {student_id,status,starts_at,ends_at}=await req.json();
  if(!student_id || !["pending","active","expired","cancelled"].includes(status)) return Response.json({error:"Invalid input"},{status:400});
  const {error}=await admin.from("subscriptions").insert({student_id,status,starts_at:starts_at||null,ends_at:ends_at||null});
  if(error) return Response.json({error:error.message},{status:400});
  return Response.json({ok:true});
});
