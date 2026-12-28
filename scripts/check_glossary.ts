// Fails when an identifier in a Swift, TypeScript or SQL file uses a word from an _Avoid_ list in
// GLOSSARY.md. Checks every tracked and new file except migrations, whose history is never renamed.
//
// Not checked: comments, strings and SQL policy names that are sentences; an avoided word that is
// also part of a glossary term ("item" in Stock item); an avoided word with a "(...)" note, which
// limits it to one context, unless the note says "in code"; and the words in `allowed`.
//
// Known limit: a TypeScript regex literal is recognised only after punctuation, `=>` or `return`.
// Elsewhere (`typeof /x/`), a quote inside it is read as the start of a string.
// Run: deno run --allow-read --allow-run=git scripts/check_glossary.ts

// Avoided words that frameworks and languages also use. Add one only for a name we did not choose.
const allowed = new Set([
  "admin", // supabaseAdmin
  "cause", // Error.cause
  "closed", // Swift ClosedRange
  "component", // URLComponents, OpenAPI components
  "group", // SwiftUI Group, SQL group by
  "match", // String.match
  "result", // Swift Result, pgTAP results_eq
  "section", // SwiftUI Section
  "status", // HTTP status
  "storage", // AuthLocalStorage
  "zone", // TimeZone
]);

type Avoided = { phrase: string; terms: string[] };

/** The lowercase singular words of an identifier or phrase: "membershipIDs" is membership, id. */
function words(text: string): string[] {
  const parts = text.match(/[A-Z]+s?(?![a-z])|[A-Z]?[a-z]+/g) ?? [];
  return parts.map((part) =>
    part.toLowerCase()
      .replace(/ies$/, "y")
      .replace(/(ss|x|ch|sh)es$/, "$1")
      .replace(/([^su])s$/, "$1")
  );
}

function parseGlossary(markdown: string): Avoided[] {
  const entries = [
    ...markdown.matchAll(/^\*\*(.+)\*\*:\n(?:.+\n)*?_Avoid_: (.+)$/gm),
  ];
  const termWords = new Set(entries.flatMap(([, term]) => words(term)));
  const terms = new Map<string, string[]>();
  for (const [, term, avoid] of entries) {
    for (const item of avoid.split(/,\s*(?![^(]*\))/)) {
      const [, text, note] = item.match(/^([^(]*)(\(.*)?$/)!;
      const phrase = words(text).join(" ");
      if (note && !note.includes("in code")) continue;
      if (termWords.has(phrase) || allowed.has(phrase)) continue;
      terms.set(phrase, [...terms.get(phrase) ?? [], term]);
    }
  }
  return [...terms].map(([phrase, terms]) => ({ phrase, terms }));
}

const slashComment = /\/\/.*|\/\*[\s\S]*?\*\//;
const string = /"(?:\\.|[^"\\\n])*"/;
const ignored: Record<string, RegExp[]> = {
  swift: [slashComment, /"""[\s\S]*?"""/, string],
  ts: [
    slashComment,
    string,
    /'(?:\\.|[^'\\\n])*'/,
    /(?<=(?:[(,=:[!&|?{};]|=>|\breturn)\s*)\/(?:\\.|\[(?:\\.|[^\]\\\n])*\]|[^/\\\n[])+\//,
    /[`{}]/, // the edges of template literals and of the code inside them
  ],
  sql: [/--.*|\/\*[\s\S]*?\*\//, /'[^']*'/, /"[^"]*"/],
};

/** A template literal's text, up to its end or to the next `${`. */
const templateText = /(?:\\[\s\S]|\$(?!\{)|[^`\\$])*(?:`|\$\{|$)/y;

/** Blanks comments, strings and SQL names that are sentences (policies), keeping the line breaks. */
function codeOnly(path: string, source: string): string {
  const patterns = ignored[path.split(".").pop()!];
  const token = new RegExp(patterns.map((p) => p.source).join("|"), "g");
  const isName = (text: string) =>
    path.endsWith(".sql") && /^"\S*"$/.test(text);
  const openBraces: number[] = []; // one count for each `${` we are inside
  let code = "";
  let end = 0;
  for (let match; (match = token.exec(source));) {
    let text = match[0];
    const innermost = openBraces.length - 1;
    if (isName(text)) continue;
    if (text === "{") {
      if (innermost >= 0) openBraces[innermost]++;
      continue;
    }
    if (text === "}") {
      if (innermost < 0 || openBraces[innermost]-- > 0) continue;
      openBraces.pop();
    }
    if (text === "`" || text === "}") {
      templateText.lastIndex = token.lastIndex;
      text += templateText.exec(source)?.[0] ?? "";
      if (text.endsWith("${")) openBraces.push(0);
    }
    code += source.slice(end, match.index) + text.replace(/[^\n]/g, " ");
    end = token.lastIndex = match.index + text.length;
  }
  return code + source.slice(end);
}

/** One message per identifier in `source` that uses an avoided word. */
export function avoidedNames(
  glossary: string,
  path: string,
  source: string,
): string[] {
  const avoided = parseGlossary(glossary);
  return codeOnly(path, source).split("\n").flatMap((line, index) =>
    (line.match(/[A-Za-z_]\w*/g) ?? []).flatMap((name) => {
      const inName = ` ${words(name).join(" ")} `;
      return avoided
        .filter(({ phrase }) => inName.includes(` ${phrase} `))
        .map(({ phrase, terms }) => {
          const use = `the glossary term is ${terms.join(" or ")}`;
          return `${path}:${index + 1}: "${name}" uses "${phrase}"; ${use}`;
        });
    })
  );
}

if (import.meta.main) {
  const glossary = await Deno.readTextFile("GLOSSARY.md");
  const listed = await new Deno.Command("git", {
    args: [
      ...["ls-files", "-z", "--cached", "--others", "--exclude-standard"],
      ...["--", "*.swift", "*.ts", "*.sql", ":!supabase/migrations"],
    ],
    stderr: "inherit",
  }).output();
  if (!listed.success) Deno.exit(1);
  const paths = new TextDecoder().decode(listed.stdout).split("\0");
  let found = 0;
  for (const path of paths.filter(Boolean)) {
    const source = await Deno.readTextFile(path).catch((error) => {
      if (error instanceof Deno.errors.NotFound) return ""; // deleted, not yet staged
      throw error;
    });
    for (const message of avoidedNames(glossary, path, source)) {
      console.error(message);
      found++;
    }
  }
  if (found > 0) {
    console.error(
      "Use the glossary term, or see `allowed` in scripts/check_glossary.ts for a framework's name.",
    );
    Deno.exit(1);
  }
  console.log("No identifier uses a word the glossary avoids.");
}
