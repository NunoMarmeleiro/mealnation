// Supabase Edge Function entry point. Routes live in app.ts.
import "@supabase/functions-js/edge-runtime.d.ts";
import { app } from "./app.ts";

export default { fetch: app.fetch };
