extends Control
var chtob_norm = false
var csnd = false
var cstxt = []
var scene = ""
var cs_scene = false
var dialogue_texts = [
"[Пушной], ты серьёзено?!",
"Серьёзно Серьёзно! Серьёзно?!",
"Всё это шоу... Ты \n СЕРЬЁЗНО хочешь...",
"[Прекратить работу корпуса]\n[ЧАСТЬ Б]",
"ХаХахЕйхАхах, Если - это так, то...",
"Мне придёться... [Четвертовать]\n[Баланс всенленной]",
"Нет смысла продолжать дальше...",
"Если ты пройдёшь дальше, ты [Одержать]\nОтжарку высшей степени блинов."]
var current_index = 0
var typing_speed = 0.02  # Скорость появления букв
var stop = false
var vopr
func _ready():
	start_dialogue()

func start_dialogue():
	current_index = 0
	show_next_text()

func show_next_text():
	stop = true
	if current_index < dialogue_texts.size():
		var current_text = dialogue_texts[current_index]
		$Label.text = ""  # Очищаем текст перед началом анимации
		await get_tree().create_timer(0).timeout  # Ждем перед началом
		if csnd:
			$AudioStreamPlayer.stream = load(cstxt[current_index])
			$AudioStreamPlayer.play()
		for char in current_text:
			$Label.text += char  # Добавляем по одной букве
			if not csnd and not char in " ":
				$AudioStreamPlayer.play()
			
			await get_tree().create_timer(typing_speed).timeout  # Ждем перед добавлением следующей буквы
		stop = false
		
		current_index += 1
	else:
		queue_free()  # Закрыть диалоговое окно после последнего сообщения

func _process(_delta):
	if stop == false:
		if Input.is_action_just_pressed("ui_accept"):  # Проверяем, нажата ли клавиша Enter
			if current_index < dialogue_texts.size():
				# Если текст уже напечатан, показываем следующий текст
				show_next_text()
			else:
				if cs_scene:
					get_tree().change_scene_to_file(scene)
				queue_free()  # Закрыть диалоговое окно, если все тексты показаны

func text(cr_text):
	dialogue_texts = cr_text
func mus(ctxt):
	csnd = true
	cstxt = ctxt
func down_text():
	$Panel.set_position(Vector2(0 , -840))

func scene_for_end(scene_s):
	scene = scene_s
	cs_scene = true

func pers(color):
	$Label.set_modulate(color)
