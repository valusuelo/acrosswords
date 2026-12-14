extends RefCounted
## Persistencia local: idioma, tutorial visto e placares por idioma.
## O desafio diario e as estatisticas sao separados por idioma ("pt"/"en"),
## pois cada idioma tem um banco de palavras e um desafio do dia proprios.

const PATH := "user://across_words.cfg"
const EPOCH_DATE := "2026-12-14T00:00:00" # desafio #1
const STAGES := 5

var cfg := ConfigFile.new()

func load_data() -> void:
	cfg.load(PATH)

func save() -> void:
	cfg.save(PATH)

func get_setting(key: String, default_value: Variant) -> Variant:
	return cfg.get_value("settings", key, default_value)

func set_setting(key: String, value: Variant) -> void:
	cfg.set_value("settings", key, value)
	save()

# --- Datas -----------------------------------------------------------------
static func local_unix() -> int:
	var bias: int = int(Time.get_time_zone_from_system().get("bias", 0))
	return int(Time.get_unix_time_from_system()) + bias * 60

static func local_day() -> int:
	return int(floor(float(local_unix()) / 86400.0))

static func puzzle_number() -> int:
	var epoch: int = int(Time.get_unix_time_from_datetime_string(EPOCH_DATE) / 86400)
	return maxi(1, local_day() - epoch + 1)

static func seconds_to_next_day() -> int:
	var now: int = local_unix()
	return 86400 - (now % 86400)

# --- Diario ----------------------------------------------------------------
func _daily_section(lang: String) -> String:
	return "daily_" + lang

func daily(lang: String) -> Dictionary:
	var s: String = _daily_section(lang)
	var dist: Array = cfg.get_value(s, "dist", [0, 0, 0, 0, 0, 0])
	return {
		"played": int(cfg.get_value(s, "played", 0)),
		"wins": int(cfg.get_value(s, "wins", 0)),
		"streak": int(cfg.get_value(s, "streak", 0)),
		"max_streak": int(cfg.get_value(s, "max_streak", 0)),
		"best_score": int(cfg.get_value(s, "best_score", 0)),
		"total_crowns": int(cfg.get_value(s, "total_crowns", 0)),
		"dist": dist,
		"last_day": int(cfg.get_value(s, "last_day", -1)),
		"last_result": cfg.get_value(s, "last_result", {}),
		"started_day": int(cfg.get_value(s, "started_day", -1)),
		"progress": cfg.get_value(s, "progress", {}),
	}

func played_today(lang: String) -> bool:
	return int(cfg.get_value(_daily_section(lang), "last_day", -1)) == local_day()

func mark_daily_started(lang: String, progress: Dictionary) -> void:
	var s: String = _daily_section(lang)
	cfg.set_value(s, "started_day", local_day())
	cfg.set_value(s, "progress", progress)
	save()

func save_daily_progress(lang: String, progress: Dictionary) -> void:
	cfg.set_value(_daily_section(lang), "progress", progress)
	save()

## Uma partida iniciada e nao concluida (aba fechada) conta como derrota.
func resolve_abandoned(lang: String) -> void:
	var s: String = _daily_section(lang)
	var started: int = int(cfg.get_value(s, "started_day", -1))
	if started < 0 or started == int(cfg.get_value(s, "last_day", -1)):
		return
	var progress: Dictionary = cfg.get_value(s, "progress", {})
	var result: Dictionary = progress.duplicate(true)
	result["victory"] = false
	result["reason"] = "abandoned"
	record_daily(lang, result, started)

func record_daily(lang: String, result: Dictionary, day: int = -999) -> void:
	var s: String = _daily_section(lang)
	if day == -999:
		day = local_day()
	if int(cfg.get_value(s, "last_day", -1)) == day:
		return
	var previous_day: int = int(cfg.get_value(s, "last_day", -1))
	var won: bool = bool(result.get("victory", false))
	cfg.set_value(s, "played", int(cfg.get_value(s, "played", 0)) + 1)
	if won:
		cfg.set_value(s, "wins", int(cfg.get_value(s, "wins", 0)) + 1)
	var streak: int = int(cfg.get_value(s, "streak", 0))
	if won:
		streak = streak + 1 if previous_day == day - 1 else 1
	else:
		streak = 0
	cfg.set_value(s, "streak", streak)
	cfg.set_value(s, "max_streak", maxi(streak, int(cfg.get_value(s, "max_streak", 0))))
	cfg.set_value(s, "best_score", maxi(int(result.get("score", 0)), int(cfg.get_value(s, "best_score", 0))))
	cfg.set_value(s, "total_crowns", int(cfg.get_value(s, "total_crowns", 0)) + int(result.get("crowns", 0)))
	var dist: Array = cfg.get_value(s, "dist", [0, 0, 0, 0, 0, 0])
	var bucket: int = STAGES if won else clampi(int(result.get("stage", 1)) - 1, 0, STAGES - 1)
	dist[bucket] = int(dist[bucket]) + 1
	cfg.set_value(s, "dist", dist)
	cfg.set_value(s, "last_day", day)
	cfg.set_value(s, "last_result", result)
	cfg.set_value(s, "started_day", day)
	save()

# --- Infinito --------------------------------------------------------------
func infinite(lang: String) -> Dictionary:
	var s: String = "infinite_" + lang
	return {
		"games": int(cfg.get_value(s, "games", 0)),
		"best_score": int(cfg.get_value(s, "best_score", 0)),
		"best_words": int(cfg.get_value(s, "best_words", 0)),
		"best_distance": int(cfg.get_value(s, "best_distance", 0)),
		"targets": int(cfg.get_value(s, "targets", 0)),
	}

func record_infinite(lang: String, result: Dictionary) -> bool:
	var s: String = "infinite_" + lang
	var record: bool = int(result.get("score", 0)) > int(cfg.get_value(s, "best_score", 0))
	cfg.set_value(s, "games", int(cfg.get_value(s, "games", 0)) + 1)
	cfg.set_value(s, "best_score", maxi(int(result.get("score", 0)), int(cfg.get_value(s, "best_score", 0))))
	cfg.set_value(s, "best_words", maxi(int(result.get("words", 0)), int(cfg.get_value(s, "best_words", 0))))
	cfg.set_value(s, "best_distance", maxi(int(result.get("distance", 0)), int(cfg.get_value(s, "best_distance", 0))))
	cfg.set_value(s, "targets", int(cfg.get_value(s, "targets", 0)) + int(result.get("targets", 0)))
	save()
	return record
