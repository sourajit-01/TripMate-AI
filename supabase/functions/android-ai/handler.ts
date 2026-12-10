export const projects: Record<string, string> = {
  tripmate: "tripmate-ai-sourajit", medimate: "medimate-ml-sm2026",
  studysync: "studysync-ai-sm2026", spendsense: "spendsense-ai-6af8a",
  bookswap: "book-swap-3bd95",
};
const places = ["Agra","Ahmedabad","Amritsar","Bengaluru","Bhopal","Bhubaneswar","Chandigarh","Chennai","Darjeeling","Dehradun","Delhi","Gangtok","Goa","Gulmarg","Hampi","Hyderabad","Jaipur","Jaisalmer","Jodhpur","Kochi","Kolkata","Konark","Leh","Lucknow","Manali","Mumbai","Munnar","Mysuru","Nainital","Ooty","Palolem","Pune","Puri","Rameswaram","Rishikesh","Shillong","Shimla","Srinagar","Udaipur","Varanasi","Varkala"];
const travel = { itinerary: "Give a short practical itinerary", budget: "Estimate typical travel costs in INR with broad ranges and assumptions", transport: "Explain practical ways to get there and around", sights: "Recommend public attractions and things to do", seasons: "Describe typical seasons and trade-offs", food: "Describe local food and dining ideas", stays: "Suggest general areas to stay and their trade-offs" };
const medicine = {
  "lab-terms": "A: reading common lab vocabulary; B: preparing questions about lab report terminology",
  "appointment-questions": "A: writing questions before a routine visit; B: organizing what to ask at a general check-in",
  "sleep-basics": "A: learning about a sleep diary; B: learning about a consistent sleep schedule",
  "hydration-basics": "A: general water habits; B: understanding general hydration vocabulary",
  "medicine-labels": "A: understanding common label parts; B: preparing questions for a pharmacist",
};
const study = {
  "study-planning": "Explain how to make a manageable weekly study plan.",
  "active-recall": "Explain active recall with a simple practice exercise.",
  "spaced-repetition": "Explain spaced repetition with an example review schedule.",
  "exam-preparation": "Give general exam preparation techniques with a checklist.",
  "focus-techniques": "Explain practical concentration and distraction-management techniques.",
};
const books = {
  "budget-engineering-books": "Suggest affordable ways to choose used engineering textbooks as a student.",
  "beginner-programming": "Suggest a few well-known beginner programming books and explain who each suits.",
  "donate-textbooks": "Explain how to prepare used textbooks for donation and what to check first.",
  "describe-used-book": "Provide a short generic example of a truthful description for a used textbook listing.",
  "bookswap-basics": "Explain what a student should check when buying, swapping, or donating a used textbook.",
};
const money = {
  spending: "Explain a general method to compare month-to-month expenses.",
  budgeting: "Explain a simple monthly budgeting technique.",
  saving: "Explain how to set a general savings goal.",
};
const lookup = (table: Record<string, string>, key: unknown) =>
  typeof key === "string" && Object.hasOwn(table, key) ? table[key] : undefined;

export function publicPrompt(b: Record<string, unknown>): string | undefined {
  if (b.app === "tripmate") {
    const task = lookup(travel, b.topic);
    if (!task || !Array.isArray(b.places) || b.places.length > 2 ||
        b.places.some((p) => typeof p !== "string" || !places.includes(p)) ||
        (b.days !== undefined &&
          (typeof b.days !== "number" || !Number.isInteger(b.days) || b.days < 1 || b.days > 14))) return;
    const where = b.places.length ? b.places.join(" and ") : "India in general";
    return task + " for " + where + (b.days ? " for " + b.days + " days" : "") +
      ". Give concise India travel planning guidance. Do not claim live prices, transport schedules, weather, availability or bookings. State assumptions and suggest verifying details.";
  }
  if (b.app === "medimate") {
    const topic = lookup(medicine, b.topic);
    if (topic) return "Choose between these two public general reading cards: " + topic +
      ". Reply exactly A or B on its own. Do not provide medical advice or diagnoses.";
  }
  if (b.app === "studysync") return lookup(study, b.topic);
  if (b.app === "spendsense") return lookup(money, b.topic);
  if (b.app === "bookswap") return lookup(books, b.topic);
}

type Identity = { uid: string; verified: boolean };
type Dependencies = {
  verify: (token: string, project: string) => Promise<Identity | null>;
  medimateConsent: (token: string, uid: string) => Promise<boolean>;
  quota: (app: string, uid: string) => Promise<boolean>;
  generate: (prompt: string) => Promise<string>;
};
function json(status: number, body: Record<string, string>) {
  return Response.json(body, {status, headers: {"cache-control":"no-store"}});
}
async function readBody(request: Request) {
  const reader = request.body?.getReader();
  if (!reader) throw new Error("Missing body");
  const decoder = new TextDecoder();
  let size = 0, raw = "";
  try {
    for (;;) {
      const {done, value} = await reader.read();
      if (done) break;
      size += value.byteLength;
      if (size > 2048) throw new Error("Body too large");
      raw += decoder.decode(value, {stream: true});
    }
    return JSON.parse(raw + decoder.decode());
  } finally {
    await reader.cancel().catch(() => {});
  }
}
const routeApps: Record<string,string> = {
  "tripmate-ai":"tripmate", "medimate-ml":"medimate",
  "spendsense-ai":"spendsense", "studysync-ai":"studysync", "bookswap":"bookswap",
};
export function createHandler(d: Dependencies) {
  return async (request: Request) => {
    if (request.method !== "POST") return json(405, {error:"POST required"});
    const token = request.headers.get("authorization")?.match(/^Bearer ([A-Za-z0-9_.-]{20,8192})$/i)?.[1];
    if (!token) return json(401, {error:"Sign in again"});
    let b;
    try { b = await readBody(request); } catch { return json(400, {error:"Invalid request"}); }
    if (!b || typeof b !== "object" || Array.isArray(b) ||
        Object.keys(b).some((k) => !["app", "topic", "places", "days"].includes(k))) {
      return json(400, {error:"Invalid request"});
    }
    const endpoint = new URL(request.url).pathname.split("/").filter(Boolean).at(-1);
    const expected = lookup(routeApps, endpoint);
    if (expected && b.app !== expected) return json(400, {error:"Invalid app for this endpoint"});
    const project = lookup(projects, b.app), prompt = publicPrompt(b);
    if (!project || !prompt) return json(400, {error:"Unsupported topic"});
    let user;
    try { user = await d.verify(token, project); } catch { return json(503, {error:"Sign-in check unavailable"}); }
    if (!user) return json(401, {error:"Sign in again"});
    if (!user.verified) return json(403, {error:"Verify email"});
    try {
      if (b.app === "medimate" && !await d.medimateConsent(token, user.uid)) return json(403, {error:"Enable education consent"});
      if (!await d.quota(b.app, user.uid)) return json(429, {error:"Daily limit reached"});
      let answer = (await d.generate(prompt)).trim();
      if (b.app === "medimate") {
        answer = answer.toUpperCase();
        if (!/^[AB]$/.test(answer)) return json(502, {error:"No reading card returned"});
      }
      return answer ? json(200, {answer:answer.slice(0, 7000)}) : json(502, {error:"No answer returned"});
    } catch (e) {
      return json(e instanceof RangeError ? 429 : 503, {error:e instanceof RangeError ? "Daily limit reached" : "Assistant temporarily unavailable"});
    }
  };
}
