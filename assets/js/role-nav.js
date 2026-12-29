(function(){
  const SUPABASE_URL="https://oqqfqisyvjroeuzusyni.supabase.co";
  const SUPABASE_PUBLISHABLE_KEY="sb_publishable_gcevF9tTAJ-R2z5YghwL5Q_WZsNdVhM";
  const ids=["itemManageNav","setBonusNav","bossManageNav"];
  function setRoleNav(role){
    const allowed=["admin","owner"].includes(String(role||"").toLowerCase());
    ids.forEach(id=>{const el=document.getElementById(id);if(el)el.hidden=!allowed;});
    const path=location.pathname.split("/").pop()||"index.html";
    document.querySelectorAll(".nav-link").forEach(a=>{
      const href=(a.getAttribute("href")||"").split("?")[0];
      a.classList.toggle("active",href===path);
      if(href===path)a.setAttribute("aria-current","page");else a.removeAttribute("aria-current");
    });
  }
  if(!window.supabase?.createClient){setRoleNav(null);return;}
  const db=window.supabase.createClient(SUPABASE_URL,SUPABASE_PUBLISHABLE_KEY);
  async function refresh(session){
    if(!session?.user){setRoleNav(null);return;}
    try{
      const {data,error}=await db.from("admin_roles").select("role").eq("user_id",session.user.id).maybeSingle();
      setRoleNav(error?null:data?.role);
    }catch(_){setRoleNav(null);}
  }
  db.auth.getSession().then(({data})=>refresh(data?.session));
  db.auth.onAuthStateChange((_event,session)=>{setTimeout(()=>refresh(session),0);});
})();