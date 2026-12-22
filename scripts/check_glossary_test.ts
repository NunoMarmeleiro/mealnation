import { assertEquals } from "jsr:@std/assert@^1";
import { avoidedNames } from "./check_glossary.ts";

const glossary = `
**Household**:
The group that shares one week plan.
_Avoid_: family, account

**Member**:
A user who belongs to a household.
_Avoid_: participant, membership

**User**:
A person who signs in.
_Avoid_: account, person (in code and docs)

**Owner**:
The one member who holds final say.
_Avoid_: admin

**Author**:
The user who wrote a recipe.
_Avoid_: owner (that is for households)

**Stock item**:
What the household has of one food.
_Avoid_: lot, inventory item

**Food**:
A generic ingredient.
_Avoid_: item, grocery

**Invite**:
A code that lets someone join.
_Avoid_: join code
`;

const check = (path: string, source: string) =>
  avoidedNames(glossary, path, source);

Deno.test("names the file, line, identifier and the term to use", () => {
  assertEquals(check("Member.swift", "let x = 1\nstruct Membership {}\n"), [
    'Member.swift:2: "Membership" uses "membership"; the glossary term is Member',
  ]);
});

Deno.test("passes names that use the glossary's terms", () => {
  assertEquals(check("Member.swift", "struct Member { let userID: UUID }"), []);
});

Deno.test("finds the word inside camelCase and snake_case names, also plural", () => {
  const found = (path: string, source: string) => check(path, source).length;
  assertEquals(found("a.swift", "let membershipID = 1"), 1);
  assertEquals(found("a.ts", "const activeMemberships = [];"), 1);
  assertEquals(found("a.ts", "class HTTPMembershipClient {}"), 1);
  assertEquals(found("a.sql", "create table household_families ();"), 1);
  assertEquals(found("a.sql", "create table MEMBERSHIP ();"), 1);
});

Deno.test("matches whole words only", () => {
  assertEquals(check("a.ts", "const allotment = accountability;"), []);
});

Deno.test("matches a phrase only as consecutive words", () => {
  assertEquals(check("a.swift", "let joinCode = code.join()"), [
    'a.swift:1: "joinCode" uses "join code"; the glossary term is Invite',
  ]);
});

Deno.test("lists every term that avoids the word", () => {
  assertEquals(check("a.ts", "let account;"), [
    'a.ts:1: "account" uses "account"; the glossary term is Household or User',
  ]);
});

Deno.test("allows a word that is part of another term", () => {
  assertEquals(check("a.swift", "let owner = 1; let stockItem = 2"), []);
});

Deno.test("allows a word avoided only in some contexts, unless that is code", () => {
  const scan =
    "**Stock capture**:\nx\n_Avoid_: scan (when meaning all three)\n";
  assertEquals(avoidedNames(scan, "a.ts", "const scan = 1;"), []);
  assertEquals(check("a.ts", "const person = 1;").length, 1);
});

Deno.test("allows the words on the exception list", () => {
  assertEquals(check("a.ts", "const supabaseAdmin = 1;"), []);
});

Deno.test("ignores comments and strings and keeps line numbers", () => {
  const swift = `// a membership
/* a
 membership */
let a = "membership \\" membership"
let b = """
  membership "quoted"
  """
let membership = 1
`;
  assertEquals(check("a.swift", swift).map((line) => line.split(" ")[0]), [
    "a.swift:8:",
  ]);
  const ts = "const a = 'membership', b = `\n${x} membership`;\n" +
    "const c = /[\"'`]membership/;\nconst membership = 1;\n";
  assertEquals(check("a.ts", ts).map((line) => line.split(" ")[0]), [
    "a.ts:4:",
  ]);
});

Deno.test("reads the code inside template literals, not their text", () => {
  const ts = [
    "const a = `membership ${membershipID} membership`;",
    "const b = `membership ${rows.map((r) => { return `family ${r.familyID}`; })}",
    "  membership ${'membership}'} \\${membership} $membership`;",
    "const c = { membership };",
  ].join("\n");
  assertEquals(
    check("a.ts", ts).map((line) => line.split(" ").slice(0, 2)),
    [["a.ts:1:", '"membershipID"'], ["a.ts:2:", '"familyID"'], [
      "a.ts:4:",
      '"membership"',
    ]],
  );
});

Deno.test("ignores a regex literal after return or an arrow", () => {
  const ts = [
    'function f() { return /["`]membership/; }',
    "const g = () => /['`]membership/;",
    "const membership = 1;",
  ].join("\n");
  assertEquals(check("a.ts", ts).map((line) => line.split(" ")[0]), [
    "a.ts:3:",
  ]);
});

Deno.test("reads SQL function bodies and quoted names, not SQL strings", () => {
  const sql = `-- the membership's row
select 'it''s a membership';
create function f() returns void as $$
  select membership from "family";
$$;
`;
  assertEquals(check("a.sql", sql).map((line) => line.split(" ")[0]), [
    "a.sql:4:",
    "a.sql:4:",
  ]);
});

Deno.test("ignores an SQL policy name that is a sentence", () => {
  const sql = `create policy "members read their households' memberships"
on "family" using (membership = '');
`;
  assertEquals(check("a.sql", sql).map((line) => line.split(" ")[1]), [
    '"family"',
    '"membership"',
  ]);
});

Deno.test("the repository's glossary avoids membership for Member", async () => {
  const real = await Deno.readTextFile(
    new URL("../GLOSSARY.md", import.meta.url),
  );
  assertEquals(avoidedNames(real, "a.swift", "struct Membership {}"), [
    'a.swift:1: "Membership" uses "membership"; the glossary term is Member',
  ]);
});
