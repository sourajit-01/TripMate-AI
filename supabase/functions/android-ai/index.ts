import {createRemoteJWKSet, jwtVerify, errors} from "npm:jose@6.2.0";
import {createHandler} from "./handler.ts";
const jwks = createRemoteJWKSet(new URL("https://www.googleapis.com/service_accounts/v1/jwk/securetoken@system.gserviceaccount.com"));
Deno.serve(createHandler({
  async verify(token, project) {
    try {
      const {payload} = await jwtVerify(token, jwks, {
        issuer: "https://securetoken.google.com/" + project, audience: project,
        algorithms: ["RS256"], requiredClaims: ["sub","exp","iat","auth_time"],
        maxTokenAge: "1h", clockTolerance: 15,
      });
      if (payload.aud !== project || typeof payload.sub !== "string" ||
          !payload.sub || payload.sub.length > 128 ||
          typeof payload.auth_time !== "number" || payload.auth_time > Math.floor(Date.now()/1000)+15 ||
          !payload.firebase || typeof payload.firebase !== "object" ||
          (payload.firebase as Record<string, unknown>).sign_in_provider === "anonymous") return null;
      return {uid:payload.sub, verified:payload.email_verified === true};
    } catch (e) {
      if (e instanceof errors.JWKSTimeout || e instanceof TypeError) throw e;
      return null;
    }
  },
  async medimateConsent(token, uid) {
    const response = await fetch("https://firestore.googleapis.com/v1/projects/medimate-ml-sm2026/databases/(default)/documents/users/" +
      encodeURIComponent(uid) + "/consent_records/health_ai", {
      headers:{authorization:"Bearer " + token}, redirect:"error", signal:AbortSignal.timeout(8000),
    });
    if ([403,404].includes(response.status)) return false;
    if (!response.ok) throw Error("Consent unavailable");
    const {fields} = await response.json();
    return fields?.granted?.booleanValue === true && fields?.version?.stringValue === "1";
  },
  async quota(app, uid) {
    const service = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY"), url = Deno.env.get("SUPABASE_URL");
    if (!service || !url) throw Error("Quota not configured");
    const hashed = new Uint8Array(await crypto.subtle.digest("SHA-256", new TextEncoder().encode(app + ":" + uid)));
    const response = await fetch(url + "/rest/v1/rpc/tripmate_claim_ai_quota", {
      method:"POST", headers:{apikey:service, authorization:"Bearer " + service, "content-type":"application/json"},
      redirect:"error", signal:AbortSignal.timeout(8000),
      body:JSON.stringify({viewer:Array.from(hashed, b=>b.toString(16).padStart(2,"0")).join("")}),
    });
    if (!response.ok) throw Error("Quota unavailable");
    return await response.json() === true;
  },
  async generate(prompt) {
    const key = Deno.env.get("GEMINI_API_KEY"), model = Deno.env.get("GEMINI_MODEL") ?? "gemini-3.1-flash-lite";
    if (!key || !/^gemini-[a-z0-9.-]+$/.test(model)) throw Error("Gemini not configured");
    const response = await fetch("https://generativelanguage.googleapis.com/v1beta/models/" + model + ":generateContent", {
      method:"POST", headers:{"x-goog-api-key":key,"content-type":"application/json"},
      redirect:"error", signal:AbortSignal.timeout(25000),
      body:JSON.stringify({contents:[{parts:[{text:prompt}]}],generationConfig:{maxOutputTokens:850}}),
    });
    if (response.status === 429) throw new RangeError("Gemini quota");
    if (!response.ok) throw Error("Gemini unavailable");
    const data = await response.json();
    return data.candidates?.[0]?.content?.parts?.filter((p: {thought?:boolean; text?:string}) => !p.thought)
      .map((p: {text?:string}) => p.text ?? "").join("") ?? "";
  },
}));
