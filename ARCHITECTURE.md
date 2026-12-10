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

На Windows запустите `Start-Yuzu.cmd` из корня проекта после установки YUZU в `upstream/h3-creator-studio`. После успешного завершения T2VA, FL2VA или Ref2VA установленный русский голос Windows произносит «Видео сгенерировано». Для ручного запуска выполните `powershell -NoProfile -File scripts/Watch-YuzuVideoSound.ps1`. Для своего аудиофайла передайте параметр `-SoundPath`. В этом режиме нужен ffplay в PATH.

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

Комплект весов хранится в `components/ltx25/split` относительно каталога моделей. В `diffusion_models` находится LTX 2.5 Uncensored v1.1 Q4_K_M, в `text_encoders/gguf` — Gemma 4 12B Q4_K_M и проектор, в `vae` — аудио- и видео-VAE. Интеграция запланирована после проверки короткого рендера в отдельном движке. Текущий движок вкладки **Video** — MiniMax-H3.
