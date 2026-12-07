class_name UiHorde
extends RefCounted
## Horde's words that follow the data: a number of waves in words (the result card says "all eight waves"; a bigger size moves the number with horde.json).

const WORDS: Array = ["zero", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven", "twelve"]


static func number_word(n: int) -> String:
	return str(WORDS[n]) if n >= 0 and n < WORDS.size() else str(n)
