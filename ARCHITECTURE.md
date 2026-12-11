# Архитектура

YUZU Creator Studio Lite запускается локально. Браузер подключается к супервизору на http://127.0.0.1:8700. Супервизор распределяет GPU между MiniMax-H3 для видео, FLUX для изображений и ACE-Step для музыки. Gemma используется для текстовых задач.

На Windows подготовьте Lite через setup.bat --lite по инструкции upstream. Для референсного видео нужны дополнительные веса MiniMax-H3. Пути компонентов и каталог Gemma задаются в studio.local.toml. Если используете отдельный диск, задайте пути к кэшам в окружении запуска. Для повторного запуска используйте run.bat из каталога YUZU.

## Модели изображений

FLUX 3 Klein предлагается по умолчанию в Lite. Переключатель позволяет выбрать Qwen Image 2.1 на вкладке изображений. Выбор сохраняется в задании, и супервизор запускает нужный экземпляр sd-server через очередь GPU.

Из каталога YUZU ревизии `7c8b273` проверьте [патч Qwen](scripts/yuzu-qwen-image.patch) командой `git apply --check <путь-к-патчу>` и примените его командой `git apply <путь-к-патчу>`. Добавьте в `studio.local.toml`:

```toml
[components.sdcpp-qwen]
port = 8644
```

В каталоге компонентов создайте `sdcpp-qwen/models`. Для запуска используются четыре файла:

| Подкаталог | Файл |
| --- | --- |
| `diffusion_models` | `qwen-image-2.1-step90000-Q4_K_M.gguf` |
| `text_encoders` | `Qwen3VL-8B-Instruct-Q4_K_M.gguf` |
| `vision` | `mmproj-Qwen3VL-8B-Instruct-F16.gguf` |
| `vae` | `qwen_image_2.1_vae_bf16.safetensors` |

Источники файлов — [Chatr Labs](https://huggingface.co/chatrlabs/Qwen-Image-2.1-Uncensored-Omni-Quantized/tree/79d823a994650dd1d9ba3222f2950a4cc088570a), [Qwen](https://huggingface.co/Qwen/Qwen3-VL-8B-Instruct-GGUF/tree/f982a07559d4a2f6c8744d840bf6fccab30eea96) и [Comfy Org](https://huggingface.co/Comfy-Org/Qwen-Image-2.1/tree/aacf31a6d48e707f352ecba714cee0680da3479b/vae). Qwen использует установленный бинарник sd-server из компонента `sdcpp`. После установки файлов запустите студию и выберите Qwen Image 2.1 в поле **Model**. Журнал загрузки находится в `logs/sdcpp-qwen.log`.

## Звуковое уведомление

На Windows запустите `Start-Yuzu.cmd` из корня проекта после установки YUZU в `upstream/h3-creator-studio`. После успешного завершения T2VA, FL2VA, Ref2VA или задания LTX установленный русский голос Windows произносит «Видео сгенерировано». Для ручного запуска выполните `powershell -NoProfile -File scripts/Watch-YuzuVideoSound.ps1`. Для своего аудиофайла передайте параметр `-SoundPath`. В этом режиме нужен ffplay в PATH.

## Офлайн-режим MiniMax-H3

После установки весов и заполнения кэша добавьте `HF_HUB_OFFLINE = "1"` в секцию `[components.h3.env]` файла `studio.local.toml`. Для версий движка, где загрузка обработчика промпта по имени репозитория не работает офлайн, проверьте из каталога MiniMax-H3 совместимость [патча](scripts/minimax-h3-offline.patch) командой `git apply --check <путь-к-патчу>` и примените его командой `git apply <путь-к-патчу>`. Перезапустите студию после настройки.

## Каталог апскейлеров

Установщики Real-ESRGAN, RTX Video Super Resolution и SeedVR2 используют общий каталог. По умолчанию это components/upscale относительно корня YUZU. Чтобы разместить инструменты и их веса на отдельном диске, задайте абсолютный путь в локальном studio.local.toml.

```toml
[upscale]
tools_dir = "<абсолютный путь к каталогу апскейлеров>"
```

Перезапустите YUZU перед установкой через кнопку Install. Выбор каталога сам по себе не скачивает модели.

## Видеомодель LTX 2.5

Комплект весов хранится в `components/ltx25/split` относительно каталога моделей. В `diffusion_models` находится LTX 2.5 Uncensored v1.1 Q4_K_M, в `text_encoders/gguf` — Gemma 4 12B Q4_K_M и проектор, в `vae` — аудио- и видео-VAE.

В **Video → T2VA → Model** доступны MiniMax-H3 и LTX 2.5. Для LTX можно выбрать 5–15 секунд с шагом в секунду и размеры 256 × 256, 544 × 320 или 1312 × 768. Видео генерируется со звуком при 24 кадрах/с и появляется в галерее в формате MP4.

Из каталога YUZU ревизии `7c8b273` после установки патча Qwen проверьте и примените [патч LTX](scripts/yuzu-ltx25-video.patch):

```powershell
git apply --check <путь-к-патчу-LTX>
git apply <путь-к-патчу-LTX>
```

В `studio.local.toml` включите модель:

```toml
[components.ltx25]
enabled = true
```

Движок ищет `sdcpp/bin/sd-cli.exe` относительно настроенного каталога компонентов. Проверенная сборка stable-diffusion.cpp — `b3319c0`. Используется видео-VAE `ltx-2.5-video-vae-conv-bf16.safetensors` и аудио-VAE `ltx25_uncensored_audio_vae.safetensors`. Перезапустите студию после настройки.

Веса подгружаются сегментами с диска при отключённой предзагрузке. Для 1312 × 768 бюджет CUDA составляет 7 ГиБ. При длительности от 8 секунд и как минимум 9 ГиБ свободной VRAM при запуске бюджет увеличивается до 8 ГиБ. На Windows студия запрашивает вытеснение страниц только для своего процесса LTX при доступной RAM ниже 3 ГиБ. При исчерпании бюджета системной RAM студия делает один повтор. Журнал движка находится в `logs/ltx25-<id>.log`.
