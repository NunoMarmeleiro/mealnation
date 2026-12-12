import { anthropic } from "@ai-sdk/anthropic";
import { google } from "@ai-sdk/google";
import { openai } from "@ai-sdk/openai";
import { createProviderRegistry } from "ai";

/**
 * Every AI use case in MealNation, by name. Feature code asks for a model by task;
 * the model behind each task is configuration (ADR-0006).
 */
export const AI_TASKS = [
  "stock-photo", // read items from a fridge/pantry photo
  "receipt", // read items from a supermarket receipt
  "recipe-extract", // turn a web page without JSON-LD into a recipe
  "recipe-generate", // invent a recipe from stock + diet
  "meal-plan", // propose a weekly plan
  "prep-session", // merge recipes into a batch-cooking timeline
] as const;

export type AiTask = (typeof AI_TASKS)[number];

/** Used when neither AI_MODEL_<TASK> nor AI_MODEL_DEFAULT is set. Free tier in development. */
export const FALLBACK_MODEL = "google:gemini-flash-latest";

const registry = createProviderRegistry({ anthropic, google, openai });

type ModelId = Parameters<typeof registry.languageModel>[0];

/** `stock-photo` → `AI_MODEL_STOCK_PHOTO`. */
export function envKeyFor(task: AiTask): string {
  return `AI_MODEL_${task.toUpperCase().replaceAll("-", "_")}`;
}

/**
 * Resolves the "provider:model" id for a task: AI_MODEL_<TASK>, then AI_MODEL_DEFAULT,
 * then FALLBACK_MODEL.
 */
export function modelIdFor(
  task: AiTask,
  getEnv: (key: string) => string | undefined = (key) => Deno.env.get(key),
): string {
  return getEnv(envKeyFor(task)) ?? getEnv("AI_MODEL_DEFAULT") ?? FALLBACK_MODEL;
}

/** The language model to pass to `generateText({ model, output: Output.object(...) })`. */
export function modelFor(
  task: AiTask,
  getEnv: (key: string) => string | undefined = (key) => Deno.env.get(key),
) {
  return registry.languageModel(modelIdFor(task, getEnv) as ModelId);
}
