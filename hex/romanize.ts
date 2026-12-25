// Devanagari -> casual Romanized Nepali ("yo kaam garnu parcha").
// Latin text passes through untouched, so mixed English is safe.
// Fix a spelling you dislike by adding the word to EXCEPTIONS.
const EXCEPTIONS: Record<string, string> = {
  "बाट": "bata", "वटा": "wata", "अब": "aba", "जब": "jaba", "तब": "taba", "आज": "aaja",
  "तर": "tara", "तिर": "tira", "भर": "bhara", "गर": "gara", "हेर": "hera", "भन": "bhana",
  "एकदम": "ekdam", "एकदमै": "ekdamai", "एकचोटि": "ekchoti", "एकपटक": "ekpatak", "एकछिन": "ekchin",
  "सरकार": "sarkar", "जनता": "janta", "मतलब": "matlab", "नेपाल": "Nepal", "काठमाडौँ": "Kathmandu",
  "काठमाडौं": "Kathmandu", "ठिक": "thik", "ठीक": "thik", "धन्यवाद": "dhanyabad", "दिन": "din", "सँग": "sanga", "गाह्रो": "garho",
  "लगभग": "lagbhag", "हेरफेर": "herfer", "विद्यार्थी": "bidyarthi", "विशेष": "bishesh", "निर": "nira",
}
const SUFFIXES = ["हरूलाई", "हरूको", "हरूले", "हरूमा", "हरू", "हरु", "लाई", "बाट", "सँग", "संग", "सम्म",
  "देखि", "पछि", "मध्ये", "निर", "तिर", "को", "का", "की", "ले", "मा"]
const CONSONANTS: Record<string, string> = {
  "क": "k", "ख": "kh", "ग": "g", "घ": "gh", "ङ": "ng", "च": "ch", "छ": "ch", "ज": "j", "झ": "jh", "ञ": "n",
  "ट": "t", "ठ": "th", "ड": "d", "ढ": "dh", "ण": "n", "त": "t", "थ": "th", "द": "d", "ध": "dh", "न": "n",
  "प": "p", "फ": "f", "ब": "b", "भ": "bh", "म": "m", "य": "y", "र": "r", "ऱ": "r", "ल": "l", "व": "v",
  "श": "sh", "ष": "sh", "स": "s", "ह": "h",
}
const SIGNS: Record<string, string> = {
  "ा": "a", "ि": "i", "ी": "i", "ु": "u", "ू": "u", "ृ": "ri", "े": "e", "ै": "ai", "ो": "o", "ौ": "au", "ॉ": "o", "ॅ": "e",
}
const VOWELS: Record<string, string> = {
  "अ": "a", "आ": "aa", "इ": "i", "ई": "i", "उ": "u", "ऊ": "u", "ऋ": "ri", "ए": "e", "ऐ": "ai", "ओ": "o", "औ": "au", "ऑ": "o",
}
const HALANT = "्"

function spell(word: string, keepFinal = false): string {
  const chars = [...word]
  let out = ""
  for (let i = 0; i < chars.length; i++) {
    const c = chars[i]!
    if (c === "ं") {
      const next = chars[i + 1]
      out += next && "पफबभम".includes(next) ? "m" : "n"
    } else if (c === "ँ") {
      const next = chars[i + 1]
      if (next && "गच".includes(next)) out += "n" // sanga, panch; otherwise unwritten
    } else if (c in VOWELS) {
      const afterVowel = /[aeiou]$/.test(out)
      out += c === "ए" && afterVowel ? "ye" : c === "आ" && afterVowel ? "a" : VOWELS[c]!
    } else if (c in CONSONANTS) {
      const next = chars[i + 1]
      if (c === "ज" && next === HALANT && chars[i + 2] === "ञ") { out += "gy"; i += 2 }
      else if (c === "च" && next === HALANT && chars[i + 2] === "छ") { out += "chh"; i += 2 }
      else out += CONSONANTS[c]!
      const after = chars[i + 1]
      if (after === HALANT) i++
      else if (after && after in SIGNS) { out += SIGNS[after]!; i++ }
      else if (after !== undefined || keepFinal || keepsFinalA(word)) out += "a"
    } else if (c >= "०" && c <= "९") out += String(c.charCodeAt(0) - 0x966)
    else if (c === "।" || c === "॥") out += "."
    // Visarga is not written in casual spelling.
  }
  // One closed syllable with a long aa: kaam, naam, saal.
  if (/^[क-ह]ा[क-ह]$/.test(word)) out = out.replace("a", "aa")
  return out
}

function keepsFinalA(word: string): boolean {
  return [...word].length === 1 ||            // ma, ra, cha, ta
    /्.$/.test(word) ||                       // garna, huncha
    /[ेए]र$/.test(word) ||                    // garera, bhayera
    /[ैइेएि]न$/.test(word) ||                 // hoina, chaina, garena, bhayena
    /छ$/.test(word)                           // garcha
}

function word(w: string): string {
  if (Object.hasOwn(EXCEPTIONS, w)) return EXCEPTIONS[w]!
  for (const suffix of SUFFIXES) {
    const stem = w.slice(0, -suffix.length)
    if (stem && w.endsWith(suffix)) return word(stem) + (EXCEPTIONS[suffix] ?? spell(suffix, true))
  }
  return spell(w)
}

export function romanize(text: string): string {
  return text.normalize("NFC").replace(/[\u093c\u200c\u200d]/g, "")
    .replace(/[।॥]/g, ".").replace(/[\u0900-\u097f]+/g, word)
}
