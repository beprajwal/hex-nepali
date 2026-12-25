import assert from "node:assert/strict"
import { test } from "node:test"
import { romanize } from "../hex/romanize.ts"

const cases: Record<string, [string, string][]> = {
  "mixed sentences": [
    ["मैले हिजो meeting मा भनेको थिएँ यो काम आज सक्नुपर्छ", "maile hijo meeting ma bhaneko thiye yo kaam aaja saknuparcha"],
    ["माथि गइसकेपछि यहाँ हाम्रो के भयो", "mathi gaisakepachi yaha hamro ke bhayo"],
  ],
  "final a is kept in verbs and particles": [
    ["गर्न", "garna"], ["हुन्छ", "huncha"], ["गरेर", "garera"], ["होइन", "hoina"], ["भएन", "bhayena"], ["म", "ma"],
  ],
  "final a is dropped in nouns": [["काम", "kaam"], ["समय", "samay"], ["विचार", "vichar"]],
  "suffixes attach to the spelled stem": [
    ["यसको", "yasko"], ["दिनमा", "dinma"], ["हामीसँग", "hamisanga"], ["मान्छेहरूलाई", "mancheharulai"],
  ],
  "exceptions": [["गाह्रो", "garho"], ["सँग", "sanga"], ["काठमाडौं", "Kathmandu"]],
  "digits, danda, and nukta": [["१२३", "123"], ["हो।", "ho."], ["पढ़े", "padhe"]],
}

for (const [name, pairs] of Object.entries(cases)) {
  test(name, () => {
    for (const [input, expected] of pairs) assert.equal(romanize(input), expected)
  })
}

test("Latin text is unchanged", () => {
  const text = "Hello, plain English stays. 42% done?"
  assert.equal(romanize(text), text)
})
