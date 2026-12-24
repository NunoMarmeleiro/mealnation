import { assertEquals, assertStringIncludes } from "jsr:@std/assert@1";

const script = new URL("./check_feature_errors.pl", import.meta.url).pathname;

/** Runs the check on a Sources directory with these files, keyed by `<module>/<file>`. */
async function check(files: Record<string, string>) {
  const dir = await Deno.makeTempDir();
  try {
    for (const [name, body] of Object.entries(files)) {
      const path = `${dir}/${name}`;
      await Deno.mkdir(path.replace(/\/[^/]+$/, ""), { recursive: true });
      await Deno.writeTextFile(path, body);
    }
    const out = await new Deno.Command("bash", {
      args: ["-c", '"$0" "$1"', script, dir],
      stdout: "piped",
      stderr: "piped",
    }).output();
    const text = new TextDecoder();
    return {
      code: out.code,
      output: text.decode(out.stdout) + text.decode(out.stderr),
    };
  } finally {
    await Deno.remove(dir, { recursive: true });
  }
}

const recipeError =
  "public enum RecipeError: Error, Equatable { case failed }\n";

/** Checks a Recipes module whose repository has these requirements. */
const checkRecipes = (requirements: string) =>
  check({
    "Recipes/RecipeError.swift": recipeError,
    "Recipes/RecipeRepository.swift":
      `public protocol RecipeRepository: Sendable {\n${requirements}\n}\n`,
  });

Deno.test("passes methods that throw the feature's error, or nothing", async () => {
  const result = await checkRecipes(`
  func recipes() async throws(RecipeError) -> [Recipe]
  func cached() async -> [Recipe]`);
  assertEquals(result.code, 0, result.output);
});

Deno.test("fails an untyped throws and names file, line and method", async () => {
  const result = await checkRecipes(`
  func recipes() async throws(RecipeError) -> [Recipe]
  func save(_ recipe: Recipe) async throws`);
  assertEquals(result.code, 1);
  assertStringIncludes(
    result.output,
    "Recipes/RecipeRepository.swift:4: RecipeRepository.save ",
  );
  assertEquals(result.output.includes("RecipeRepository.recipes"), false);
});

for (
  const [what, requirement, method] of [
    ["any Error", "func save() throws(any Error)", "save"],
    ["an undeclared error", "func save() throws(ProfileError)", "save"],
    [
      "a signature over several lines",
      "func save(\n    _ recipe: Recipe,\n    at time: Date\n  )\n    async throws\n    -> Recipe",
      "save",
    ],
    ["a throwing initialiser", "init(id: UUID) throws", "init"],
    ["a throwing getter", "var count: Int { get async throws }", "count"],
    [
      "a throwing subscript",
      "subscript(id: UUID) -> Recipe { get throws }",
      "subscript",
    ],
    [
      "a method that also takes a typed closure",
      "func each(_ body: () throws(RecipeError) -> Void) throws",
      "each",
    ],
    [
      "a comment between method and effect",
      "func save() /* throws(RecipeError) */ throws",
      "save",
    ],
  ]
) {
  Deno.test(`fails ${what}`, async () => {
    const result = await checkRecipes(`  ${requirement}`);
    assertEquals(result.code, 1, result.output);
    assertStringIncludes(
      result.output,
      `Recipes/RecipeRepository.swift:2: RecipeRepository.${method} `,
    );
  });
}

for (
  const [what, requirement] of [
    ["comments", "/// Never `async throws`.\n  /* throws */ func save() async"],
    ["closure parameters", "func each(_ body: (Recipe) async throws -> Void)"],
    ["returned closures", "func loader() -> () async throws -> Recipe"],
    ["closure properties", "var onSave: () throws -> Void { get }"],
    [
      "closure type aliases",
      "func save()\n  typealias Body = () throws -> Void",
    ],
  ]
) {
  Deno.test(`ignores throws in ${what}`, async () => {
    const result = await checkRecipes(`  ${requirement}`);
    assertEquals(result.code, 0, result.output);
  });
}

Deno.test("passes typed initialisers, getters and signatures over several lines", async () => {
  const result = await checkRecipes(`
  init(id: UUID) throws(RecipeError)
  var count: Int { get async throws(RecipeError) }
  func save(
    _ recipe: Recipe
  ) async throws(
    Recipes.RecipeError
  ) -> Recipe`);
  assertEquals(result.code, 0, result.output);
});

Deno.test("fails another feature's error type", async () => {
  const result = await check({
    "Recipes/RecipeError.swift": recipeError,
    "Plan/PlanRepository.swift":
      "protocol PlanRepository {\n  func plan() throws(RecipeError)\n  func week() throws(Recipes.RecipeError)\n}\n",
  });
  assertEquals(result.code, 1);
  assertStringIncludes(result.output, "2: PlanRepository.plan ");
  assertStringIncludes(result.output, "3: PlanRepository.week ");
});

for (
  const [what, type] of [
    ["", "enum RecipeError { case failed }"],
    [" of a type with other conformances", "enum RecipeError: Equatable {}"],
  ]
) {
  Deno.test(`passes an error made one by an extension${what}`, async () => {
    const result = await check({
      "Recipes/RecipeError.swift": type,
      "Recipes/RecipeError+Error.swift":
        "extension RecipeError: Sendable, Error {}\n",
      "Recipes/RecipeRepository.swift":
        "protocol RecipeRepository {\n  func save() throws(RecipeError)\n}\n",
    });
    assertEquals(result.code, 0, result.output);
  });
}

Deno.test("fails another module's type that the feature extends to be an error", async () => {
  const result = await check({
    "Common/Recipe.swift": "public struct Recipe {}\n",
    "Recipes/RecipeRepository.swift":
      "extension Recipe: Error {}\nprotocol RecipeRepository {\n  func save() throws(Recipe)\n}\n",
  });
  assertEquals(result.code, 1, result.output);
});

Deno.test("fails a type of the feature that is not an error", async () => {
  const result = await check({
    "Recipes/RecipeRepository.swift":
      "struct Recipe: Equatable {}\nprotocol RecipeRepository {\n  func save() throws(Recipe)\n}\n",
  });
  assertEquals(result.code, 1, result.output);
});

Deno.test("checks a feature's protocols whatever they are called", async () => {
  const result = await check({
    "Session/SessionClient.swift":
      "public protocol SessionClient {\n  func signOut() async throws\n}\n",
  });
  assertEquals(result.code, 1);
  assertStringIncludes(result.output, "SessionClient.signOut ");
});

Deno.test("ignores protocols of modules that are not features", async () => {
  const untyped = "protocol Source {\n  func read() throws\n}\n";
  const result = await check({
    "Common/Source.swift": untyped,
    "APIClient/Source.swift": untyped,
    "SupabaseBackend/Session/Source.swift": untyped,
    "Recipes/RecipeRepository.swift":
      "protocol RecipeRepository {\n  func count() -> Int\n}\n",
  });
  assertEquals(result.code, 0, result.output);
});

Deno.test("fails when it finds no feature protocol to check", async () => {
  const result = await check({ "Common/Recipe.swift": "struct Recipe {}\n" });
  assertEquals(result.code !== 0, true);
  assertStringIncludes(result.output, "no protocol found");
});

/** Checks a Recipes module, next to a Foods one, with this file in it. */
const checkFile = (path: string, code: string) =>
  check({
    "Foods/Domain/Food.swift": "public struct Food {}\n",
    "Common/RequestFailure.swift": "public enum RequestFailure {}\n",
    "SupabaseBackend/Connection.swift": "struct Connection {}\n",
    "Recipes/Domain/RecipeRepository.swift":
      "protocol RecipeRepository {\n  func count() -> Int\n}\n",
    [path]: code,
  });

for (
  const line of [
    "import SwiftUI",
    "import Observation",
    "import SupabaseBackend",
    "@preconcurrency import SwiftUI",
    "public import SwiftUI",
    "import struct SwiftUI.Color",
  ]
) {
  Deno.test(`fails a Domain folder with "${line}"`, async () => {
    const result = await checkFile(
      "Recipes/Domain/Recipe.swift",
      `import Foundation\n${line}\n`,
    );
    assertEquals(result.code, 1, result.output);
    assertStringIncludes(result.output, "Recipes/Domain/Recipe.swift:2: ");
  });
}

Deno.test("passes a Domain folder that imports Foundation, Common and another feature", async () => {
  const result = await checkFile(
    "Recipes/Domain/Recipe.swift",
    "import Common\nimport Foods\nimport Foundation\n// import SwiftUI\n",
  );
  assertEquals(result.code, 0, result.output);
});

Deno.test("lets a UI folder import SwiftUI", async () => {
  const result = await checkFile(
    "Recipes/UI/RecipeView.swift",
    "import SwiftUI\n",
  );
  assertEquals(result.code, 0, result.output);
});
