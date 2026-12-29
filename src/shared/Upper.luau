--!strict
-- Mayúsculas de verdad: string.upper no toca las letras con tilde ni la ñ.
local ACCENTS =
	{ ["á"] = "Á", ["é"] = "É", ["í"] = "Í", ["ó"] = "Ó", ["ú"] = "Ú", ["ü"] = "Ü", ["ñ"] = "Ñ" }

return function(text: string): string
	return (string.gsub(string.upper(text), "\xC3[\xA0-\xBF]", ACCENTS))
end
