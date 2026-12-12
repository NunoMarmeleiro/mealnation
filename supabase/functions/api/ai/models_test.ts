import { assertEquals } from "@std/assert";
import { envKeyFor, FALLBACK_MODEL, modelIdFor } from "./models.ts";

const env = (vars: Record<string, string>) => (key: string) => vars[key];

Deno.test("envKeyFor maps task names to env vars", () => {
  assertEquals(envKeyFor("stock-photo"), "AI_MODEL_STOCK_PHOTO");
});

Deno.test("task-specific model wins over the default", () => {
  const getEnv = env({
    AI_MODEL_DEFAULT: "google:gemini-flash-latest",
    AI_MODEL_MEAL_PLAN: "anthropic:claude-sonnet-5-5",
  });
  assertEquals(modelIdFor("meal-plan", getEnv), "anthropic:claude-sonnet-5-5");
  assertEquals(modelIdFor("receipt", getEnv), "google:gemini-flash-latest");
});

Deno.test("falls back when nothing is configured", () => {
  assertEquals(modelIdFor("receipt", env({})), FALLBACK_MODEL);
});
