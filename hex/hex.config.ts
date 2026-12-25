import { defineHexConfig } from "@hex/commands"
import { romanize } from "./romanize.ts"

export default defineHexConfig({
  transformations: {
    "romanize-nepali": {
      name: "Romanize Nepali",
      description: "Write Devanagari in Latin letters; English is left as it is",
      transform: (text) => romanize(text),
    },
  },
})
