class_name LocaleSetting
extends RefCounted
## The game's language (the gameplay/language setting): the locales a player can pick and
## applying one to the TranslationServer. "" follows the system's language, as before the
## setting existed. Text drawn from translation keys follows at once; the Settings service
## applies the setting at start and whenever it changes.
## Bible: docs/bible/technical-architecture.md#input-accessibility-and-localisation

## The setting's values in menu order: system, English, Brazilian Portuguese.
const LOCALES: Array[String] = ["", "en", "pt_BR"]
## Each value's name on its key: the system key is translated, a language names itself.
const NAMES: Dictionary[String, String] = {
	"": "LANGUAGE_SYSTEM",
	"en": "English",
	"pt_BR": "Português",
}


## Sets the TranslationServer to [param locale] ("" or an unknown value: the system's).
static func apply(locale: String) -> void:
	TranslationServer.set_locale(resolve(locale))


## The locale [param locale] stands for: itself when it is one of [constant LOCALES], else
## the system's.
static func resolve(locale: String) -> String:
	if locale.is_empty() or not LOCALES.has(locale):
		return OS.get_locale()
	return locale
