import { assertEquals, assertStringIncludes, assertThrows } from "@std/assert";
import { AI_TASKS, envKeyFor, FALLBACK_MODEL, modelFor, modelIdFor } from "./models.ts";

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

Deno.test("modelFor resolves every registered provider without API keys", () => {
  for (const id of ["google:gemini-flash-latest", "anthropic:claude-sonnet-5-5", "openai:gpt-5"]) {
    const model = modelFor("receipt", env({ AI_MODEL_DEFAULT: id }));
    assertEquals(model.modelId, id.split(":")[1]);
  }
});

Deno.test("modelFor rejects a provider that is not registered", () => {
  assertThrows(
    () => modelFor("receipt", env({ AI_MODEL_DEFAULT: "gemini:flash" })),
    Error,
    "gemini",
  );
});

Deno.test("every AI task's env var is documented in .env.example", async () => {
  const example = await Deno.readTextFile(new URL("../../.env.example", import.meta.url));
  for (const task of AI_TASKS) assertStringIncludes(example, envKeyFor(task));
});
