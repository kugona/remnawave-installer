/* ==========================================================================
   Akami Converter — Application Controller (MD3 Expressive Media Studio)
   ========================================================================== */

(() => {
  'use strict';

  let E = window.AkamiEngines || null;
  let enginesPromise = null;

  function ensureEngines() {
    if (E) return Promise.resolve(E);
    if (enginesPromise) return enginesPromise;
    enginesPromise = new Promise((resolve, reject) => {
      const s = document.createElement('script');
      s.src = '/encoders.js';
      s.async = true;
      s.onload = () => {
        E = window.AkamiEngines;
        resolve(E);
      };
      s.onerror = () => reject(new Error('Failed to load converter engines.'));
      document.head.appendChild(s);
    });
    return enginesPromise;
  }

  // ------------------------------------------------------------------------
  // Internationalization (EN / RU)
  // ------------------------------------------------------------------------
  const I18N = {
    en: {
      brand_tag: 'Media Engine',
      nav_workspace: 'Workspace',
      nav_presets: 'Presets',
      nav_formats: 'Formats',
      nav_api: 'CLI & API',
      engine_ready: 'Local Engine',
      badge_pipeline: 'Batch Transcode Pipeline',
      badge_zero_retention: 'Client-side & Chunked I/O',
      hero_title: 'Convert media, archives & datasets at full fidelity.',
      hero_subtitle: 'Transcode high-resolution images, 24-bit studio audio, video clips, ZIP bundles, and structured data directly in your browser—with live visual comparison, waveform inspection, and lossless packaging.',
      btn_select_files: 'Select files',
      btn_try_samples: 'Load sample bundle',
      stat_queued: 'Queued files',
      stat_input: 'Input volume',
      stat_output: 'Output volume',
      stat_delta: 'Size delta',
      drop_title: 'Drop files anywhere to start a batch',
      drop_desc: 'Supports PNG, JPEG, WebP, AVIF, SVG, BMP, WAV, MP3, FLAC, OGG, MP4, WebM, MOV, ZIP, JSON, CSV, YAML, XML & arbitrary binary chunks. Paste with Ctrl+V.',
      queue_heading: 'Processing queue',
      filter_all: 'All',
      filter_image: 'Images',
      filter_audio: 'Audio',
      filter_video: 'Video',
      filter_archive: 'Archives',
      filter_data: 'Data',
      btn_convert_all: 'Convert all',
      menu_download_zip: 'Download outputs as ZIP',
      menu_pack_raw: 'Archive original queue to ZIP',
      menu_merge_pdf: 'Merge queued images to PDF',
      menu_clear_queue: 'Clear queue',
      empty_queue_title: 'No files in queue yet',
      empty_queue_sub: 'Drop media, datasets, or archives above—or load the built-in sample bundle to test WebP comparison, 48 kHz audio resampling, and CSV-to-JSON conversion.',
      inspector_idle_title: 'Pipeline Inspector',
      inspector_idle_meta: 'Select a file in the queue to configure codecs & preview output',
      cap_img_title: 'Visual Image Studio',
      cap_img_desc: 'Real-time before/after split preview, quality curve, resize, rotate, EXIF strip, BMP/ICO/PDF encoders.',
      cap_aud_title: 'Studio Audio DSP',
      cap_aud_desc: 'Interactive waveform, 8–96 kHz resampling, 16/24/32-bit PCM WAV, AIFF, Opus WebM, peak normalization & trim.',
      cap_vid_title: 'Video & Frame Pipeline',
      cap_vid_desc: 'VP9/VP8 WebM transcode, pure-JS LZW animated GIF89a export, WAV audio strip, and keyframe PNG pack.',
      cap_pkg_title: 'Archives, Data & Chunks',
      cap_pkg_desc: 'Native Deflate ZIP creation & extraction, JSON/CSV/TSV/YAML/XML conversion, SHA-256 hashing & multi-part chunking.',
      lbl_target_format: 'Target format',
      btn_convert_file: 'Convert file',
      btn_download: 'Download',
      presets_badge: 'Production Profiles',
      presets_title: 'Curated Encoding Presets',
      presets_desc: 'Apply standardized output targets across your active queue in one click. Profiles match common web delivery, studio mastering, archival, and dataset distribution specs.',
      formats_badge: 'Codec & Container Support',
      formats_title: 'Supported Formats & Runtime Capabilities',
      formats_desc: 'Live feature probe of your browser native encoders alongside Akami Converter built-in binary writers (BMP, ICO, PDF 1.4, PCM/Float WAV, AIFF, GIF89a, Deflate ZIP).',
      th_format: 'Format',
      th_category: 'Category',
      th_mime: 'MIME Type',
      th_direction: 'Direction',
      th_engine: 'Encoder / Runtime',
      th_status: 'Browser Support',
      api_badge: 'High-Throughput Automation',
      api_title: 'Streaming CLI & Chunked Transfer Reference',
      api_desc: 'Designed for multi-gigabyte asset pipelines over HTTP/2. Use chunked uploads, deterministic SHA-256 manifests, and streaming downloads for automated CI/CD or studio render farms.',
      api_card1_title: 'Chunked Multipart Job Submission',
      api_card1_sub: 'Stream large raw captures (4K ProRes, 24-bit WAV stems, multi-GB archives) using HTTP/2 multiplexed chunks.',
      api_card2_title: 'Akami CLI Batch Runner',
      api_card2_sub: 'Recursive directory transcoding with concurrent workers, content-addressed cache, and checksum verification.',
      api_card3_title: 'Chunk Manifest Specification',
      api_card3_sub: 'Generated automatically by the Workspace Chunk Splitter for resumable multi-part transfers and integrity validation.',
      api_card4_title: 'Transfer & Codec Limits',
      api_card4_sub: 'Reference characteristics for browser-local execution and HTTP/2 streaming workers.',
      spec_transport: 'Transport',
      spec_chunk: 'Chunk Window',
      spec_hash: 'Integrity',
      spec_audio: 'Audio Precision',
      spec_privacy: 'Privacy Model',
      spec_privacy_val: 'Workspace runs 100% locally in-memory',
      footer_note: 'Local WebCodecs, WebAudio & Deflate Media Studio',
      drag_overlay_title: 'Release to add files to Akami Converter',
      drag_overlay_sub: 'Images, audio, video, ZIP archives & structured data',
      apply_preset: 'Apply preset',
      copied: 'Copied to clipboard',
      converted_ok: 'Converted',
      samples_loaded: 'Sample media bundle loaded (PNG, 48 kHz WAV, CSV)',
      meta_entries: 'entries',
      meta_records: 'records',
      set_quality: 'Compression quality',
      set_resize: 'Resize preset',
      set_rotate: 'Rotation',
      set_grayscale: 'Grayscale filter',
      set_contrast: 'Contrast',
      set_samplerate: 'Sample rate',
      set_channels: 'Channels',
      set_norm: 'Peak normalization',
      set_trim: 'Trim range (sec)',
      set_resolution: 'Target resolution',
      set_bitrate: 'Video bitrate',
      set_clip_limit: 'Clip limit (GIF / Frames, sec)',
      set_mute: 'Mute audio track',
      set_pretty: 'Pretty-print / indent output',
      set_chunk_size: 'Chunk size per part',
    },
    ru: {
      brand_tag: 'Медиа-движок',
      nav_workspace: 'Студия',
      nav_presets: 'Пресеты',
      nav_formats: 'Форматы',
      nav_api: 'CLI и API',
      engine_ready: 'Локальный движок',
      badge_pipeline: 'Пакетный конвейер',
      badge_zero_retention: 'Локальная обработка и чанки',
      hero_title: 'Конвертация медиа, архивов и данных без потерь качества.',
      hero_subtitle: 'Транскодируйте изображения высокого разрешения, студийное 24-бит аудио, видеофрагменты, ZIP-архивы и таблицы прямо в браузере — с живым сравнением, осциллограммой и контрольными суммами.',
      btn_select_files: 'Выбрать файлы',
      btn_try_samples: 'Загрузить примеры',
      stat_queued: 'Файлов в очереди',
      stat_input: 'Входной объём',
      stat_output: 'Итоговый объём',
      stat_delta: 'Изменение размера',
      drop_title: 'Перетащите файлы сюда для запуска пакета',
      drop_desc: 'Поддержка PNG, JPEG, WebP, AVIF, SVG, BMP, WAV, MP3, FLAC, OGG, MP4, WebM, MOV, ZIP, JSON, CSV, YAML, XML и разбивки на бинарные чанки. Вставка по Ctrl+V.',
      queue_heading: 'Очередь обработки',
      filter_all: 'Все',
      filter_image: 'Изображения',
      filter_audio: 'Аудио',
      filter_video: 'Видео',
      filter_archive: 'Архивы',
      filter_data: 'Данные',
      btn_convert_all: 'Конвертировать все',
      menu_download_zip: 'Скачать результаты одним ZIP',
      menu_pack_raw: 'Упаковать исходники в ZIP',
      menu_merge_pdf: 'Склеить изображения в PDF',
      menu_clear_queue: 'Очистить очередь',
      empty_queue_title: 'Очередь пока пуста',
      empty_queue_sub: 'Перетащите файлы выше или нажмите «Загрузить примеры», чтобы сразу проверить сравнение WebP, ресемплинг 48 кГц WAV и конвертацию CSV в JSON.',
      inspector_idle_title: 'Инспектор конвейера',
      inspector_idle_meta: 'Выберите файл в очереди для настройки кодеков и предпросмотра',
      cap_img_title: 'Студия изображений',
      cap_img_desc: 'Сравнение «До / После» в реальном времени, кривая качества, ресайз, поворот, удаление EXIF, кодировщики BMP/ICO/PDF.',
      cap_aud_title: 'Студийное аудио DSP',
      cap_aud_desc: 'Осциллограмма, ресемплинг 8–96 кГц, 16/24/32-бит PCM WAV, AIFF, Opus WebM, нормализация пиков и обрезка.',
      cap_vid_title: 'Видео и раскадровка',
      cap_vid_desc: 'Перекодирование в WebM VP9/VP8, нативный LZW GIF89a, извлечение аудио WAV и экспорт ключевых кадров в ZIP.',
      cap_pkg_title: 'Архивы, данные и чанки',
      cap_pkg_desc: 'Создание и распаковка Deflate ZIP, конвертация JSON/CSV/TSV/YAML/XML, SHA-256 и нарезка файлов с манифестом.',
      lbl_target_format: 'Целевой формат',
      btn_convert_file: 'Конвертировать',
      btn_download: 'Скачать',
      presets_badge: 'Производственные профили',
      presets_title: 'Готовые профили кодирования',
      presets_desc: 'Применяйте выверенные профили ко всей очереди одним кликом — для веб-доставки, студийного мастеринга, архивации и обмена датасетами.',
      formats_badge: 'Кодеки и контейнеры',
      formats_title: 'Поддерживаемые форматы и возможности браузера',
      formats_desc: 'Автоматическая проверка нативных кодеков вашего браузера и встроенных бинарных кодировщиков Akami Converter (BMP, ICO, PDF 1.4, WAV, AIFF, GIF89a, Deflate ZIP).',
      th_format: 'Формат',
      th_category: 'Категория',
      th_mime: 'MIME-тип',
      th_direction: 'Направление',
      th_engine: 'Кодировщик',
      th_status: 'Поддержка',
      api_badge: 'Высокоскоростная автоматизация',
      api_title: 'Потоковый CLI и передача чанками',
      api_desc: 'Спроектировано для многогигабайтных медиа-пайплайнов поверх HTTP/2: чанкованная загрузка, детерминированные SHA-256 манифесты и потоковая выгрузка.',
      api_card1_title: 'Чанкованная отправка задач по HTTP/2',
      api_card1_sub: 'Потоковая загрузка крупных исходников (4K ProRes, 24-бит WAV-стемы, многогигабайтные архивы).',
      api_card2_title: 'Пакетный раннер Akami CLI',
      api_card2_sub: 'Рекурсивное транскодирование каталогов с пулом воркеров и проверкой контрольных сумм.',
      api_card3_title: 'Спецификация манифеста чанков',
      api_card3_sub: 'Генерируется инструментом нарезки для возобновляемой передачи и проверки целостности.',
      api_card4_title: 'Параметры потоков и кодеков',
      api_card4_sub: 'Технические характеристики локального движка и потокового HTTP/2 конвейера.',
      spec_transport: 'Транспорт',
      spec_chunk: 'Размер чанка',
      spec_hash: 'Целостность',
      spec_audio: 'Точность аудио',
      spec_privacy: 'Приватность',
      spec_privacy_val: 'Студия работает 100% локально в памяти',
      footer_note: 'Локальная студия WebCodecs, WebAudio и Deflate',
      drag_overlay_title: 'Отпустите файлы для добавления в Akami Converter',
      drag_overlay_sub: 'Изображения, аудио, видео, ZIP-архивы и структурированные данные',
      apply_preset: 'Применить профиль',
      copied: 'Скопировано в буфер обмена',
      converted_ok: 'Готово',
      samples_loaded: 'Тестовый пакет загружен (PNG, 48 кГц WAV, CSV)',
      meta_entries: 'элементов',
      meta_records: 'записей',
      set_quality: 'Качество сжатия',
      set_resize: 'Размер изображения',
      set_rotate: 'Поворот',
      set_grayscale: 'Оттенки серого',
      set_contrast: 'Контрастность',
      set_samplerate: 'Частота дискретизации',
      set_channels: 'Каналы',
      set_norm: 'Нормализация пиков',
      set_trim: 'Обрезка (сек)',
      set_resolution: 'Целевое разрешение',
      set_bitrate: 'Битрейт видео',
      set_clip_limit: 'Лимит фрагмента (GIF / кадры, сек)',
      set_mute: 'Отключить звуковую дорожку',
      set_pretty: 'Форматировать с отступами',
      set_chunk_size: 'Размер одного чанка',
    },
  };

  // ------------------------------------------------------------------------
  // Lightweight Lazy Feature Detection (Zero Canvas Work at Page Load)
  // ------------------------------------------------------------------------
  const hasRecorder = typeof MediaRecorder !== 'undefined';
  const CAPS = {
    canWebP: true,
    canAvif: false,
    canVp9: hasRecorder && MediaRecorder.isTypeSupported('video/webm;codecs=vp9,opus'),
    canVp8: hasRecorder && MediaRecorder.isTypeSupported('video/webm;codecs=vp8,opus'),
    canMp4Rec: hasRecorder && MediaRecorder.isTypeSupported('video/mp4'),
    canOpus: hasRecorder && MediaRecorder.isTypeSupported('audio/webm;codecs=opus'),
    canDeflate: typeof CompressionStream !== 'undefined',
    canWebCrypto: !!(window.crypto && window.crypto.subtle),
    canWebCodecs: typeof VideoDecoder !== 'undefined',
    probedCanvas: false,
  };

  function probeCanvasCodecs() {
    if (CAPS.probedCanvas) return;
    CAPS.probedCanvas = true;
    try {
      const c = document.createElement('canvas');
      c.width = 2;
      c.height = 2;
      CAPS.canWebP = c.toDataURL('image/webp').startsWith('data:image/webp');
      CAPS.canAvif = c.toDataURL('image/avif').startsWith('data:image/avif');
      if (CAPS.canAvif && !FORMATS_BY_CAT.image.some((f) => f.id === 'avif')) {
        FORMATS_BY_CAT.image.splice(3, 0, { id: 'avif', label: 'AVIF', ext: 'avif', mime: 'image/avif', quality: true });
      }
    } catch {
      // Ignore probe failure
    }
  }

  // ------------------------------------------------------------------------
  // State
  // ------------------------------------------------------------------------
  const state = {
    lang: localStorage.getItem('akami_lang') || 'en',
    theme:
      localStorage.getItem('akami_theme') ||
      (window.matchMedia('(prefers-color-scheme: dark)').matches ? 'dark' : 'light'),
    activeView: 'workspace',
    activeFilter: 'all',
    items: [],
    selectedId: null,
    compareSplit: 50,
    previewDebounce: null,
    nextId: 1,
  };

  // Format catalogs per category
  const FORMATS_BY_CAT = {
    image: [
      { id: 'webp', label: 'WebP', ext: 'webp', mime: 'image/webp', quality: true },
      { id: 'jpeg', label: 'JPEG', ext: 'jpg', mime: 'image/jpeg', quality: true },
      { id: 'png', label: 'PNG', ext: 'png', mime: 'image/png', quality: false },
      ...(CAPS.canAvif ? [{ id: 'avif', label: 'AVIF', ext: 'avif', mime: 'image/avif', quality: true }] : []),
      { id: 'bmp', label: 'BMP', ext: 'bmp', mime: 'image/bmp', quality: false },
      { id: 'ico', label: 'ICO', ext: 'ico', mime: 'image/x-icon', quality: false },
      { id: 'pdf', label: 'PDF', ext: 'pdf', mime: 'application/pdf', quality: true },
    ],
    audio: [
      { id: 'wav16', label: 'WAV 16-bit', ext: 'wav', mime: 'audio/wav' },
      { id: 'wav24', label: 'WAV 24-bit', ext: 'wav', mime: 'audio/wav' },
      { id: 'wav32', label: 'WAV 32f', ext: 'wav', mime: 'audio/wav' },
      { id: 'aiff', label: 'AIFF', ext: 'aiff', mime: 'audio/aiff' },
      ...(CAPS.canOpus ? [{ id: 'opus', label: 'WebM Opus', ext: 'webm', mime: 'audio/webm' }] : []),
    ],
    video: [
      ...(CAPS.canVp9 || CAPS.canVp8 ? [{ id: 'webm', label: 'WebM VP9', ext: 'webm', mime: 'video/webm' }] : []),
      ...(CAPS.canMp4Rec ? [{ id: 'mp4', label: 'MP4', ext: 'mp4', mime: 'video/mp4' }] : []),
      { id: 'gif', label: 'GIF89a', ext: 'gif', mime: 'image/gif' },
      { id: 'wav', label: 'Extract WAV', ext: 'wav', mime: 'audio/wav' },
      { id: 'frames_zip', label: 'Frames ZIP', ext: 'zip', mime: 'application/zip' },
    ],
    archive: [
      { id: 'repack_zip', label: 'Repack ZIP', ext: 'zip', mime: 'application/zip' },
      { id: 'chunks_zip', label: 'Split Chunks', ext: 'chunks.zip', mime: 'application/zip' },
    ],
    data: [
      { id: 'json', label: 'JSON', ext: 'json', mime: 'application/json' },
      { id: 'csv', label: 'CSV', ext: 'csv', mime: 'text/csv' },
      { id: 'tsv', label: 'TSV', ext: 'tsv', mime: 'text/tab-separated-values' },
      { id: 'yaml', label: 'YAML', ext: 'yaml', mime: 'application/yaml' },
      { id: 'xml', label: 'XML', ext: 'xml', mime: 'application/xml' },
      { id: 'html', label: 'HTML Table', ext: 'html', mime: 'text/html' },
    ],
    binary: [
      { id: 'zip', label: 'Deflate ZIP', ext: 'zip', mime: 'application/zip' },
      { id: 'chunks_zip', label: 'Chunk Pack', ext: 'chunks.zip', mime: 'application/zip' },
      { id: 'base64', label: 'Base64 TXT', ext: 'b64.txt', mime: 'text/plain' },
    ],
  };

  const CAT_META = {
    image: { icon: 'image', badge: 'badge-teal', cls: 'icon-teal', label: 'IMG' },
    audio: { icon: 'graphic_eq', badge: 'badge-indigo', cls: 'icon-indigo', label: 'AUD' },
    video: { icon: 'movie', badge: 'badge-blue', cls: 'icon-blue', label: 'VID' },
    archive: { icon: 'folder_zip', badge: 'badge-amber', cls: 'icon-amber', label: 'ZIP' },
    data: { icon: 'data_object', badge: 'badge-blue', cls: 'icon-blue', label: 'DATA' },
    binary: { icon: 'deployed_code', badge: 'badge-amber', cls: 'icon-amber', label: 'BIN' },
  };

  // ------------------------------------------------------------------------
  // DOM References
  // ------------------------------------------------------------------------
  const $ = (id) => document.getElementById(id);
  const el = {
    fileInput: $('fileInput'),
    btnPickFiles: $('btnPickFiles'),
    btnLoadSamples: $('btnLoadSamples'),
    dropzone: $('dropzone'),
    dragOverlay: $('dragOverlay'),
    queueList: $('queueList'),
    emptyQueueState: $('emptyQueueState'),
    queueBadge: $('queueBadge'),
    statCount: $('statCount'),
    statInputSize: $('statInputSize'),
    statOutputSize: $('statOutputSize'),
    statDelta: $('statDelta'),
    btnConvertAll: $('btnConvertAll'),
    btnBatchMenu: $('btnBatchMenu'),
    batchMenu: $('batchMenu'),
    inspectorIcon: $('inspectorIcon'),
    inspectorTitle: $('inspectorTitle'),
    inspectorMeta: $('inspectorMeta'),
    inspectorIdle: $('inspectorIdle'),
    inspectorBody: $('inspectorBody'),
    previewStage: $('previewStage'),
    formatMimeHint: $('formatMimeHint'),
    formatButtonGroup: $('formatButtonGroup'),
    settingsStack: $('settingsStack'),
    checksumBox: $('checksumBox'),
    hashSha256: $('hashSha256'),
    hashCrc32: $('hashCrc32'),
    btnHashSelected: $('btnHashSelected'),
    btnConvertSelected: $('btnConvertSelected'),
    btnDownloadSelected: $('btnDownloadSelected'),
    themeToggle: $('themeToggle'),
    themeIcon: $('themeIcon'),
    langToggle: $('langToggle'),
    langLabel: $('langLabel'),
    snackbar: $('snackbar'),
    snackbarIcon: $('snackbarIcon'),
    snackbarText: $('snackbarText'),
    presetsGrid: $('presetsGrid'),
    formatSearch: $('formatSearch'),
    formatsTableBody: $('formatsTableBody'),
    engineStatusText: $('engineStatusText'),
    footerHost: $('footerHost'),
  };

  // ------------------------------------------------------------------------
  // Utilities
  // ------------------------------------------------------------------------
  function t(key) {
    return (I18N[state.lang] && I18N[state.lang][key]) || I18N.en[key] || key;
  }

  function formatBytes(bytes) {
    if (!Number.isFinite(bytes) || bytes < 0) return '0 B';
    if (bytes < 1024) return `${bytes} B`;
    const units = ['KB', 'MB', 'GB', 'TB'];
    let val = bytes / 1024;
    let idx = 0;
    while (val >= 1024 && idx < units.length - 1) {
      val /= 1024;
      idx++;
    }
    return `${val.toFixed(val >= 100 ? 0 : val >= 10 ? 1 : 2)} ${units[idx]}`;
  }

  function formatDuration(sec) {
    if (!Number.isFinite(sec) || sec <= 0) return '0:00';
    const m = Math.floor(sec / 60);
    const s = Math.floor(sec % 60);
    return `${m}:${String(s).padStart(2, '0')}`;
  }

  function stripExt(name) {
    const idx = name.lastIndexOf('.');
    return idx > 0 ? name.slice(0, idx) : name;
  }

  function escapeHtml(str) {
    return String(str)
      .replace(/&/g, '&amp;')
      .replace(/</g, '&lt;')
      .replace(/>/g, '&gt;')
      .replace(/"/g, '&quot;');
  }

  let snackbarTimer = null;
  function showSnackbar(message, icon = 'check_circle') {
    el.snackbarIcon.textContent = icon;
    el.snackbarText.textContent = message;
    el.snackbar.classList.add('is-visible');
    clearTimeout(snackbarTimer);
    snackbarTimer = setTimeout(() => {
      el.snackbar.classList.remove('is-visible');
    }, 3200);
  }

  function triggerDownload(blob, filename) {
    const url = URL.createObjectURL(blob);
    const a = document.createElement('a');
    a.href = url;
    a.download = filename;
    document.body.appendChild(a);
    a.click();
    a.remove();
    setTimeout(() => URL.revokeObjectURL(url), 4000);
  }

  function detectCategory(file) {
    const mime = (file.type || '').toLowerCase();
    const ext = (file.name.split('.').pop() || '').toLowerCase();
    if (mime.startsWith('image/') || ['png', 'jpg', 'jpeg', 'webp', 'avif', 'gif', 'bmp', 'svg', 'ico'].includes(ext)) {
      return 'image';
    }
    if (mime.startsWith('audio/') || ['wav', 'mp3', 'ogg', 'flac', 'm4a', 'aac', 'aiff', 'aif', 'opus'].includes(ext)) {
      return 'audio';
    }
    if (mime.startsWith('video/') || ['mp4', 'webm', 'mov', 'mkv', 'ogv', 'm4v'].includes(ext)) {
      return 'video';
    }
    if (ext === 'zip' || mime === 'application/zip' || mime === 'application/x-zip-compressed') {
      return 'archive';
    }
    if (['json', 'csv', 'tsv', 'yaml', 'yml', 'xml'].includes(ext)) {
      return 'data';
    }
    return 'binary';
  }

  function createDefaultSettings(category, file) {
    const ext = (file.name.split('.').pop() || '').toLowerCase();
    switch (category) {
      case 'image':
        return {
          target: ext === 'webp' ? 'png' : 'webp',
          quality: 84,
          maxDim: 0,
          customW: 0,
          customH: 0,
          lockAspect: true,
          rotate: 0,
          grayscale: false,
          brightness: 100,
          contrast: 100,
        };
      case 'audio':
        return {
          target: ext === 'wav' && CAPS.canOpus ? 'opus' : 'wav24',
          sampleRate: 0,
          channels: 'keep',
          normalizeDb: '-1',
          fadeIn: 0,
          fadeOut: 0,
          trimStart: 0,
          trimEnd: 0,
        };
      case 'video':
        return {
          target: CAPS.canVp9 || CAPS.canVp8 ? 'webm' : 'gif',
          maxHeight: 720,
          bitrateMbps: 6,
          fps: 24,
          mute: false,
          clipMaxSec: 8,
        };
      case 'archive':
        return {
          target: 'repack_zip',
          chunkMb: 10,
        };
      case 'data':
        return {
          target: ext === 'json' ? 'csv' : 'json',
          pretty: true,
        };
      default:
        return {
          target: 'zip',
          chunkMb: 10,
        };
    }
  }

  // ------------------------------------------------------------------------
  // Theme & Localization
  // ------------------------------------------------------------------------
  function applyTheme(theme) {
    state.theme = theme;
    document.documentElement.setAttribute('data-theme', theme);
    localStorage.setItem('akami_theme', theme);
    el.themeIcon.textContent = theme === 'dark' ? 'light_mode' : 'dark_mode';
    const metaTheme = document.querySelector('meta[name="theme-color"]');
    if (metaTheme) metaTheme.setAttribute('content', theme === 'dark' ? '#111318' : '#0B57D0');
  }

  function applyLanguage(lang) {
    state.lang = lang;
    localStorage.setItem('akami_lang', lang);
    document.documentElement.lang = lang;
    el.langLabel.textContent = lang.toUpperCase();
    document.querySelectorAll('[data-i18n]').forEach((node) => {
      const key = node.getAttribute('data-i18n');
      if (I18N[lang] && I18N[lang][key]) {
        node.textContent = I18N[lang][key];
      }
    });
    if (renderedViews.presets) renderPresets();
    if (renderedViews.formats) renderFormatsTable();
    if (state.items.length > 0) renderInspector();
  }

  // ------------------------------------------------------------------------
  // View Navigation (Lazy-Renders Secondary Tabs on First Visit)
  // ------------------------------------------------------------------------
  const renderedViews = { presets: false, formats: false, api: false };

  function switchView(viewName) {
    state.activeView = viewName;
    document.querySelectorAll('.view-section').forEach((sec) => {
      sec.classList.toggle('is-active', sec.id === `view-${viewName}`);
    });
    document.querySelectorAll('[data-nav]').forEach((btn) => {
      btn.classList.toggle('is-active', btn.getAttribute('data-nav') === viewName);
    });
    if (viewName === 'presets' && !renderedViews.presets) {
      renderedViews.presets = true;
      renderPresets();
    } else if (viewName === 'formats' && !renderedViews.formats) {
      renderedViews.formats = true;
      probeCanvasCodecs();
      renderFormatsTable();
    } else if (viewName === 'api' && !renderedViews.api) {
      renderedViews.api = true;
      renderApiDocs();
    }
    window.scrollTo({ top: 0, behavior: 'instant' });
  }

  // ------------------------------------------------------------------------
  // File Ingestion & Metadata Preparation
  // ------------------------------------------------------------------------
  async function addFiles(fileList) {
    const incoming = Array.from(fileList || []);
    if (incoming.length === 0) return;

    let firstNewId = null;

    for (const file of incoming) {
      const category = detectCategory(file);
      const id = `item-${state.nextId++}`;
      if (!firstNewId) firstNewId = id;

      const item = {
        id,
        file,
        name: file.name,
        size: file.size,
        category,
        settings: createDefaultSettings(category, file),
        status: 'ready', // ready | working | done | error
        progress: 0,
        errorMsg: '',
        sourceUrl: URL.createObjectURL(file),
        outputBlob: null,
        outputUrl: null,
        outputName: null,
        previewBlob: null,
        previewUrl: null,
        hashes: null,
        meta: {},
      };

      state.items.push(item);
      prepareItemMetadata(item);
    }

    if (!state.selectedId || state.items.length === incoming.length) {
      state.selectedId = firstNewId;
    }

    renderQueue();
    updateStats();
    renderInspector();
  }

  async function prepareItemMetadata(item) {
    try {
      if (item.category === 'image') {
        const img = await loadImage(item.sourceUrl);
        item.meta.width = img.naturalWidth;
        item.meta.height = img.naturalHeight;
        item.meta.img = img;
        item.settings.customW = img.naturalWidth;
        item.settings.customH = img.naturalHeight;
        renderQueue();
        if (state.selectedId === item.id) {
          renderInspector();
          scheduleImagePreview(item);
        }
      } else if (item.category === 'audio') {
        const ab = await item.file.arrayBuffer();
        const audioCtx = new (window.AudioContext || window.webkitAudioContext)();
        const decoded = await audioCtx.decodeAudioData(ab.slice(0));
        audioCtx.close().catch(() => {});
        item.meta.audioBuffer = decoded;
        item.meta.duration = decoded.duration;
        item.meta.sampleRate = decoded.sampleRate;
        item.meta.channels = decoded.numberOfChannels;
        item.settings.trimEnd = Number(decoded.duration.toFixed(2));
        renderQueue();
        if (state.selectedId === item.id) renderInspector();
      } else if (item.category === 'video') {
        const v = document.createElement('video');
        v.preload = 'metadata';
        v.src = item.sourceUrl;
        await new Promise((resolve, reject) => {
          v.onloadedmetadata = resolve;
          v.onerror = reject;
        });
        item.meta.width = v.videoWidth;
        item.meta.height = v.videoHeight;
        item.meta.duration = v.duration;
        item.settings.clipMaxSec = Math.min(8, Math.max(1, Math.round(v.duration)));
        renderQueue();
        if (state.selectedId === item.id) renderInspector();
      } else if (item.category === 'archive') {
        await ensureEngines();
        const ab = await item.file.arrayBuffer();
        item.meta.zipBuffer = ab;
        item.meta.zipEntries = E.parseZip(ab);
        renderQueue();
        if (state.selectedId === item.id) renderInspector();
      } else if (item.category === 'data') {
        await ensureEngines();
        const text = await item.file.text();
        item.meta.rawText = text;
        item.meta.sourceFormat = E.detectDataFormat(item.name, text);
        item.meta.parsedData = E.parseData(text, item.meta.sourceFormat);
        item.meta.rowCount = Array.isArray(item.meta.parsedData)
          ? item.meta.parsedData.length
          : Object.keys(item.meta.parsedData || {}).length;
        renderQueue();
        if (state.selectedId === item.id) renderInspector();
      }
    } catch (err) {
      item.meta.parseError = err.message;
      if (state.selectedId === item.id) renderInspector();
    }
  }

  function loadImage(src) {
    return new Promise((resolve, reject) => {
      const img = new Image();
      img.onload = () => resolve(img);
      img.onerror = () => reject(new Error('Image decode failed.'));
      img.src = src;
    });
  }

  // ------------------------------------------------------------------------
  // Rendering: Queue & Stats
  // ------------------------------------------------------------------------
  function updateStats() {
    const count = state.items.length;
    const totalIn = state.items.reduce((s, it) => s + it.size, 0);
    const doneItems = state.items.filter((it) => it.outputBlob);
    const totalOut = doneItems.reduce((s, it) => s + it.outputBlob.size, 0);
    const doneIn = doneItems.reduce((s, it) => s + it.size, 0);

    el.statCount.textContent = String(count);
    el.queueBadge.textContent = String(count);
    el.statInputSize.textContent = formatBytes(totalIn);
    el.statOutputSize.textContent = doneItems.length > 0 ? formatBytes(totalOut) : '0 B';

    if (doneItems.length > 0 && doneIn > 0) {
      const pct = ((totalOut - doneIn) / doneIn) * 100;
      const sign = pct > 0 ? '+' : '';
      el.statDelta.textContent = `${sign}${pct.toFixed(1)}%`;
    } else {
      el.statDelta.textContent = '—';
    }

    el.btnConvertAll.disabled = count === 0;
    el.btnBatchMenu.disabled = count === 0;
    el.dropzone.classList.toggle('is-compact', count > 0);
  }

  function getItemMetaSummary(item) {
    const parts = [formatBytes(item.size)];
    if (item.category === 'image' && item.meta.width) {
      parts.push(`${item.meta.width}×${item.meta.height}`);
    } else if (item.category === 'audio' && item.meta.duration) {
      parts.push(`${formatDuration(item.meta.duration)} · ${(item.meta.sampleRate / 1000).toFixed(1)} kHz`);
    } else if (item.category === 'video' && item.meta.width) {
      parts.push(`${item.meta.width}×${item.meta.height} · ${formatDuration(item.meta.duration)}`);
    } else if (item.category === 'archive' && item.meta.zipEntries) {
      parts.push(`${item.meta.zipEntries.length} ${t('meta_entries')}`);
    } else if (item.category === 'data' && item.meta.rowCount !== undefined) {
      parts.push(`${item.meta.sourceFormat.toUpperCase()} · ${item.meta.rowCount} ${t('meta_records')}`);
    }
    return parts.join(' · ');
  }

  function renderQueue() {
    const filtered = state.items.filter(
      (it) => state.activeFilter === 'all' || it.category === state.activeFilter
    );

    if (state.items.length === 0) {
      el.queueList.innerHTML = '';
      el.queueList.appendChild(el.emptyQueueState);
      el.emptyQueueState.hidden = false;
      return;
    }

    el.emptyQueueState.hidden = true;
    const frag = document.createDocumentFragment();

    for (const item of filtered) {
      const cat = CAT_META[item.category] || CAT_META.binary;
      const formats = FORMATS_BY_CAT[item.category] || FORMATS_BY_CAT.binary;
      const row = document.createElement('div');
      row.className = `queue-item${item.id === state.selectedId ? ' is-selected' : ''}`;
      row.dataset.id = item.id;

      let deltaHtml = '';
      if (item.status === 'done' && item.outputBlob) {
        const pct = ((item.outputBlob.size - item.size) / Math.max(1, item.size)) * 100;
        const cls = pct <= 0 ? 'savings-good' : 'savings-grow';
        deltaHtml = `<span>→ ${formatBytes(item.outputBlob.size)}</span> <span class="savings-tag ${cls}">${pct > 0 ? '+' : ''}${pct.toFixed(1)}%</span>`;
      } else if (item.status === 'error') {
        deltaHtml = `<span style="color:var(--md-sys-color-error)">${escapeHtml(item.errorMsg || 'Failed')}</span>`;
      }

      const thumbHtml =
        item.category === 'image'
          ? `<div class="item-thumb"><img src="${item.sourceUrl}" alt=""></div>`
          : `<div class="item-thumb ${cat.cls}"><span class="material-symbols-rounded">${cat.icon}</span></div>`;

      const optionsHtml = formats
        .map(
          (f) =>
            `<option value="${f.id}"${f.id === item.settings.target ? ' selected' : ''}>${f.label}</option>`
        )
        .join('');

      const progressCls =
        item.status === 'done' ? ' is-done' : item.status === 'error' ? ' is-error' : '';

      row.innerHTML = `
        ${thumbHtml}
        <div class="item-info">
          <div class="item-name-row">
            <span class="item-name" title="${escapeHtml(item.name)}">${escapeHtml(item.name)}</span>
            <span class="item-cat-pill ${cat.badge}">${cat.label}</span>
          </div>
          <div class="item-meta-row">
            <span>${escapeHtml(getItemMetaSummary(item))}</span>
            ${deltaHtml}
          </div>
          ${
            item.status === 'working' || item.status === 'done' || item.status === 'error'
              ? `<div class="item-progress-track"><div class="item-progress-fill${progressCls}" style="width:${item.progress}%"></div></div>`
              : ''
          }
        </div>
        <div class="item-actions">
          <select class="item-format-select" data-action="format" aria-label="Output format">${optionsHtml}</select>
          ${
            item.status === 'done' && item.outputBlob
              ? `<button type="button" class="md-btn md-btn-tonal md-btn-sm" data-action="download" title="Download output"><span class="material-symbols-rounded">download</span></button>`
              : `<button type="button" class="md-btn md-btn-tonal md-btn-sm" data-action="convert" title="Convert now"><span class="material-symbols-rounded">play_arrow</span></button>`
          }
          <button type="button" class="icon-btn-sm" data-action="remove" title="Remove from queue"><span class="material-symbols-rounded">close</span></button>
        </div>
      `;

      row.addEventListener('click', (e) => {
        const actionEl = e.target.closest('[data-action]');
        if (actionEl) {
          e.stopPropagation();
          const act = actionEl.dataset.action;
          if (act === 'remove') removeItem(item.id);
          else if (act === 'convert') convertItem(item);
          else if (act === 'download' && item.outputBlob) triggerDownload(item.outputBlob, item.outputName);
          return;
        }
        state.selectedId = item.id;
        renderQueue();
        renderInspector();
      });

      const fmtSelect = row.querySelector('[data-action="format"]');
      fmtSelect.addEventListener('click', (e) => e.stopPropagation());
      fmtSelect.addEventListener('change', (e) => {
        item.settings.target = e.target.value;
        resetItemOutput(item);
        if (state.selectedId === item.id) {
          renderInspector();
          if (item.category === 'image') scheduleImagePreview(item);
        }
      });

      frag.appendChild(row);
    }

    el.queueList.innerHTML = '';
    el.queueList.appendChild(frag);
  }

  function updateItemProgress(item) {
    const row = el.queueList.querySelector(`.queue-item[data-id="${item.id}"]`);
    if (!row) return;
    const fill = row.querySelector('.item-progress-fill');
    if (fill) fill.style.width = `${item.progress}%`;
  }

  function resetItemOutput(item) {
    if (item.outputUrl) {
      URL.revokeObjectURL(item.outputUrl);
      item.outputUrl = null;
    }
    item.outputBlob = null;
    item.outputName = null;
    item.status = 'ready';
    item.progress = 0;
    item.errorMsg = '';
    updateStats();
  }

  function removeItem(id) {
    const idx = state.items.findIndex((it) => it.id === id);
    if (idx < 0) return;
    const [removed] = state.items.splice(idx, 1);
    if (removed.sourceUrl) URL.revokeObjectURL(removed.sourceUrl);
    if (removed.outputUrl) URL.revokeObjectURL(removed.outputUrl);
    if (removed.previewUrl) URL.revokeObjectURL(removed.previewUrl);

    if (state.selectedId === id) {
      state.selectedId = state.items[0] ? state.items[0].id : null;
    }
    renderQueue();
    updateStats();
    renderInspector();
  }

  function clearQueue() {
    for (const it of state.items) {
      if (it.sourceUrl) URL.revokeObjectURL(it.sourceUrl);
      if (it.outputUrl) URL.revokeObjectURL(it.outputUrl);
      if (it.previewUrl) URL.revokeObjectURL(it.previewUrl);
    }
    state.items = [];
    state.selectedId = null;
    renderQueue();
    updateStats();
    renderInspector();
  }

  // ------------------------------------------------------------------------
  // Rendering: Right-Hand Live Inspector
  // ------------------------------------------------------------------------
  function getSelectedItem() {
    return state.items.find((it) => it.id === state.selectedId) || null;
  }

  function renderInspector() {
    const item = getSelectedItem();
    if (!item) {
      el.inspectorIcon.textContent = 'tune';
      el.inspectorTitle.textContent = t('inspector_idle_title');
      el.inspectorMeta.textContent = t('inspector_idle_meta');
      el.inspectorIdle.hidden = false;
      el.inspectorBody.hidden = true;
      el.btnHashSelected.hidden = true;
      return;
    }

    const cat = CAT_META[item.category] || CAT_META.binary;
    const formats = FORMATS_BY_CAT[item.category] || FORMATS_BY_CAT.binary;
    const currentFmt = formats.find((f) => f.id === item.settings.target) || formats[0];

    el.inspectorIcon.textContent = cat.icon;
    el.inspectorTitle.textContent = item.name;
    el.inspectorMeta.textContent = getItemMetaSummary(item);
    el.inspectorIdle.hidden = true;
    el.inspectorBody.hidden = false;
    el.btnHashSelected.hidden = false;

    el.formatMimeHint.textContent = currentFmt ? currentFmt.mime : '';
    el.btnDownloadSelected.hidden = !(item.status === 'done' && item.outputBlob);

    // Checksums display
    if (item.hashes) {
      el.checksumBox.hidden = false;
      el.hashSha256.textContent = item.hashes.sha256;
      el.hashCrc32.textContent = item.hashes.crc32;
    } else {
      el.checksumBox.hidden = true;
    }

    // Connected Format Button Group
    el.formatButtonGroup.innerHTML = '';
    for (const fmt of formats) {
      const btn = document.createElement('button');
      btn.type = 'button';
      btn.className = `seg-btn${fmt.id === item.settings.target ? ' is-selected' : ''}`;
      btn.textContent = fmt.label;
      btn.addEventListener('click', () => {
        item.settings.target = fmt.id;
        resetItemOutput(item);
        renderQueue();
        renderInspector();
        if (item.category === 'image') scheduleImagePreview(item);
      });
      el.formatButtonGroup.appendChild(btn);
    }

    renderPreviewStage(item);
    renderSettingsControls(item);
  }

  function renderPreviewStage(item) {
    el.previewStage.innerHTML = '';

    if (item.category === 'image') {
      const afterSrc = item.outputUrl || item.previewUrl || item.sourceUrl;
      const afterBytes = item.outputBlob
        ? item.outputBlob.size
        : item.previewBlob
          ? item.previewBlob.size
          : item.size;

      const wrap = document.createElement('div');
      wrap.className = 'compare-wrap';
      wrap.innerHTML = `
        <img class="compare-layer" src="${item.sourceUrl}" alt="Original">
        <div class="compare-after-clip" id="compareClip" style="clip-path:inset(0 0 0 ${state.compareSplit}%)">
          <img class="compare-layer" id="compareAfterImg" src="${afterSrc}" alt="Converted preview">
        </div>
        <div class="compare-divider" id="compareDivider" style="left:${state.compareSplit}%">
          <div class="compare-handle"><span class="material-symbols-rounded" style="font-size:18px">drag_indicator</span></div>
        </div>
        <span class="compare-tag tag-left">SRC · ${formatBytes(item.size)}</span>
        <span class="compare-tag tag-right" id="compareAfterTag">${item.settings.target.toUpperCase()} · ${formatBytes(afterBytes)}</span>
      `;

      let dragging = false;
      const updateSplit = (clientX) => {
        const rect = wrap.getBoundingClientRect();
        const pct = Math.max(4, Math.min(96, ((clientX - rect.left) / rect.width) * 100));
        state.compareSplit = pct;
        const clip = wrap.querySelector('#compareClip');
        const div = wrap.querySelector('#compareDivider');
        if (clip) clip.style.clipPath = `inset(0 0 0 ${pct}%)`;
        if (div) div.style.left = `${pct}%`;
      };

      wrap.addEventListener('pointerdown', (e) => {
        dragging = true;
        wrap.setPointerCapture(e.pointerId);
        updateSplit(e.clientX);
      });
      wrap.addEventListener('pointermove', (e) => {
        if (dragging) updateSplit(e.clientX);
      });
      wrap.addEventListener('pointerup', () => {
        dragging = false;
      });

      el.previewStage.appendChild(wrap);
      if (!item.previewBlob && item.meta.img) {
        scheduleImagePreview(item);
      }
    } else if (item.category === 'audio') {
      const stage = document.createElement('div');
      stage.className = 'audio-stage';
      stage.innerHTML = `
        <canvas class="waveform-canvas" id="waveformCanvas" width="600" height="160"></canvas>
        <div class="audio-controls-bar">
          <audio controls src="${item.outputUrl || item.sourceUrl}"></audio>
        </div>
      `;
      el.previewStage.appendChild(stage);
      if (item.meta.audioBuffer) {
        drawWaveform(stage.querySelector('#waveformCanvas'), item.meta.audioBuffer);
      }
    } else if (item.category === 'video') {
      const stage = document.createElement('div');
      stage.className = 'video-stage';
      stage.innerHTML = `<video controls playsinline src="${item.outputUrl || item.sourceUrl}"></video>`;
      el.previewStage.appendChild(stage);
    } else if (item.category === 'archive') {
      const list = document.createElement('div');
      list.className = 'zip-entries-list';
      const entries = item.meta.zipEntries || [];
      if (entries.length === 0) {
        list.innerHTML = `<div class="zip-entry-row"><span>Reading archive directory...</span></div>`;
      } else {
        for (const entry of entries) {
          const row = document.createElement('div');
          row.className = 'zip-entry-row';
          const ratio =
            entry.uncompressedSize > 0
              ? Math.round((1 - entry.compressedSize / entry.uncompressedSize) * 100)
              : 0;
          row.innerHTML = `
            <span class="zip-entry-name" title="${escapeHtml(entry.name)}">${escapeHtml(entry.name)}</span>
            <div class="zip-entry-meta">
              <span>${formatBytes(entry.uncompressedSize)}${ratio > 0 ? ` (-${ratio}%)` : ''}</span>
              ${
                entry.isDir
                  ? ''
                  : `<button type="button" class="icon-btn-sm" title="Extract file"><span class="material-symbols-rounded">download</span></button>`
              }
            </div>
          `;
          const dlBtn = row.querySelector('button');
          if (dlBtn) {
            dlBtn.addEventListener('click', async () => {
              try {
                const blob = await E.extractZipEntry(item.meta.zipBuffer, entry);
                const cleanName = entry.name.split('/').pop() || 'extracted.bin';
                triggerDownload(blob, cleanName);
                showSnackbar(`Extracted ${cleanName}`);
              } catch (err) {
                showSnackbar(err.message, 'error');
              }
            });
          }
          list.appendChild(row);
        }
      }
      el.previewStage.appendChild(list);
    } else if (item.category === 'data') {
      const pre = document.createElement('pre');
      pre.className = 'data-preview-box';
      try {
        if (item.meta.parsedData !== undefined) {
          const outText = E.serializeData(item.meta.parsedData, item.settings.target, {
            pretty: item.settings.pretty,
          });
          pre.textContent = outText.length > 2600 ? outText.slice(0, 2600) + '\n… (preview truncated)' : outText;
        } else {
          pre.textContent = item.meta.parseError || 'Parsing dataset...';
        }
      } catch (err) {
        pre.textContent = `Preview error: ${err.message}`;
      }
      el.previewStage.appendChild(pre);
    } else {
      const pre = document.createElement('pre');
      pre.className = 'data-preview-box';
      pre.textContent = `Binary stream: ${item.name}\nSize: ${formatBytes(item.size)} (${item.size.toLocaleString()} bytes)\nMIME: ${item.file.type || 'application/octet-stream'}\nMode: Ready for Deflate ZIP, Chunk Split, or SHA-256 verification.`;
      el.previewStage.appendChild(pre);
    }
  }

  function drawWaveform(canvas, audioBuffer) {
    const ctx = canvas.getContext('2d');
    const w = canvas.width;
    const h = canvas.height;
    ctx.clearRect(0, 0, w, h);

    const data = audioBuffer.getChannelData(0);
    const barCount = 96;
    const step = Math.max(1, Math.floor(data.length / barCount));
    const barWidth = (w - 24) / barCount;

    const primary = getComputedStyle(document.documentElement)
      .getPropertyValue('--md-sys-color-primary')
      .trim() || '#0B57D0';

    ctx.fillStyle = primary;
    for (let i = 0; i < barCount; i++) {
      let peak = 0;
      const start = i * step;
      for (let j = 0; j < step && start + j < data.length; j += Math.max(1, Math.floor(step / 40))) {
        const v = Math.abs(data[start + j]);
        if (v > peak) peak = v;
      }
      const barH = Math.max(4, peak * (h - 24));
      const x = 12 + i * barWidth;
      const y = (h - barH) / 2;
      ctx.beginPath();
      ctx.roundRect(x + 1, y, Math.max(2, barWidth - 2.5), barH, 3);
      ctx.fill();
    }
  }

  function renderSettingsControls(item) {
    el.settingsStack.innerHTML = '';
    const s = item.settings;

    if (item.category === 'image') {
      const formats = FORMATS_BY_CAT.image;
      const fmt = formats.find((f) => f.id === s.target);
      const showQuality = fmt && fmt.quality;

      const html = `
        ${
          showQuality
            ? `<div class="setting-group">
                <div class="setting-row">
                  <span class="setting-title">${escapeHtml(t('set_quality'))}</span>
                  <span class="setting-val" id="valQuality">${s.quality}%</span>
                </div>
                <input type="range" class="md-range" id="rngQuality" min="10" max="100" value="${s.quality}">
              </div>`
            : ''
        }
        <div class="setting-group">
          <div class="setting-row">
            <span class="setting-title">${escapeHtml(t('set_resize'))}</span>
            <select class="md-select" id="selMaxDim">
              <option value="0"${s.maxDim === 0 ? ' selected' : ''}>Original (${item.meta.width || '—'}×${item.meta.height || '—'})</option>
              <option value="3840"${s.maxDim === 3840 ? ' selected' : ''}>4K UHD (3840 px)</option>
              <option value="2560"${s.maxDim === 2560 ? ' selected' : ''}>2K QHD (2560 px)</option>
              <option value="1920"${s.maxDim === 1920 ? ' selected' : ''}>Full HD (1920 px)</option>
              <option value="1280"${s.maxDim === 1280 ? ' selected' : ''}>Web HD (1280 px)</option>
              <option value="800"${s.maxDim === 800 ? ' selected' : ''}>Compact (800 px)</option>
            </select>
          </div>
          <div class="setting-row">
            <span class="setting-title">${escapeHtml(t('set_rotate'))}</span>
            <select class="md-select" id="selRotate">
              <option value="0"${s.rotate === 0 ? ' selected' : ''}>0°</option>
              <option value="90"${s.rotate === 90 ? ' selected' : ''}>90° CW</option>
              <option value="180"${s.rotate === 180 ? ' selected' : ''}>180°</option>
              <option value="270"${s.rotate === 270 ? ' selected' : ''}>270° CW</option>
            </select>
          </div>
        </div>
        <div class="setting-group">
          <div class="setting-row">
            <span class="setting-title">${escapeHtml(t('set_grayscale'))}</span>
            <label class="md-switch">
              <input type="checkbox" id="chkGrayscale"${s.grayscale ? ' checked' : ''}>
              <span class="md-switch-track"></span>
            </label>
          </div>
          <div class="setting-row">
            <span class="setting-title">${escapeHtml(t('set_contrast'))}</span>
            <span class="setting-val" id="valContrast">${s.contrast}%</span>
          </div>
          <input type="range" class="md-range" id="rngContrast" min="60" max="160" value="${s.contrast}">
        </div>
      `;
      el.settingsStack.innerHTML = html;

      const rngQ = $('rngQuality');
      if (rngQ) {
        rngQ.addEventListener('input', () => {
          s.quality = Number(rngQ.value);
          $('valQuality').textContent = `${s.quality}%`;
          scheduleImagePreview(item);
        });
      }
      $('selMaxDim').addEventListener('change', (e) => {
        s.maxDim = Number(e.target.value);
        scheduleImagePreview(item);
      });
      $('selRotate').addEventListener('change', (e) => {
        s.rotate = Number(e.target.value);
        scheduleImagePreview(item);
      });
      $('chkGrayscale').addEventListener('change', (e) => {
        s.grayscale = e.target.checked;
        scheduleImagePreview(item);
      });
      $('rngContrast').addEventListener('input', (e) => {
        s.contrast = Number(e.target.value);
        $('valContrast').textContent = `${s.contrast}%`;
        scheduleImagePreview(item);
      });
    } else if (item.category === 'audio') {
      const dur = item.meta.duration ? item.meta.duration.toFixed(2) : '0';
      el.settingsStack.innerHTML = `
        <div class="setting-group">
          <div class="setting-row">
            <span class="setting-title">${escapeHtml(t('set_samplerate'))}</span>
            <select class="md-select" id="selSampleRate">
              <option value="0"${s.sampleRate === 0 ? ' selected' : ''}>Original (${item.meta.sampleRate || 48000} Hz)</option>
              <option value="96000"${s.sampleRate === 96000 ? ' selected' : ''}>96 kHz (Hi-Res)</option>
              <option value="48000"${s.sampleRate === 48000 ? ' selected' : ''}>48 kHz (Studio / Video)</option>
              <option value="44100"${s.sampleRate === 44100 ? ' selected' : ''}>44.1 kHz (CD)</option>
              <option value="22050"${s.sampleRate === 22050 ? ' selected' : ''}>22.05 kHz (Voice)</option>
              <option value="16000"${s.sampleRate === 16000 ? ' selected' : ''}>16 kHz (ASR / Speech)</option>
            </select>
          </div>
          <div class="setting-row">
            <span class="setting-title">${escapeHtml(t('set_channels'))}</span>
            <select class="md-select" id="selChannels">
              <option value="keep"${s.channels === 'keep' ? ' selected' : ''}>Keep source</option>
              <option value="stereo"${s.channels === 'stereo' ? ' selected' : ''}>Stereo (2.0)</option>
              <option value="mono"${s.channels === 'mono' ? ' selected' : ''}>Mono (1.0 downmix)</option>
            </select>
          </div>
          <div class="setting-row">
            <span class="setting-title">${escapeHtml(t('set_norm'))}</span>
            <select class="md-select" id="selNorm">
              <option value="-1"${s.normalizeDb === '-1' ? ' selected' : ''}>-1.0 dBFS (Streaming)</option>
              <option value="-3"${s.normalizeDb === '-3' ? ' selected' : ''}>-3.0 dBFS (Broadcast)</option>
              <option value="off"${s.normalizeDb === 'off' ? ' selected' : ''}>Off (Bit-exact gain)</option>
            </select>
          </div>
        </div>
        <div class="setting-group">
          <div class="setting-row">
            <span class="setting-title">${escapeHtml(t('set_trim'))}</span>
            <div class="inline-inputs">
              <input type="number" class="md-input md-input-sm" id="inpTrimStart" min="0" max="${dur}" step="0.1" value="${s.trimStart}">
              <span>–</span>
              <input type="number" class="md-input md-input-sm" id="inpTrimEnd" min="0.1" max="${dur}" step="0.1" value="${s.trimEnd || dur}">
            </div>
          </div>
        </div>
      `;

      $('selSampleRate').addEventListener('change', (e) => { s.sampleRate = Number(e.target.value); });
      $('selChannels').addEventListener('change', (e) => { s.channels = e.target.value; });
      $('selNorm').addEventListener('change', (e) => { s.normalizeDb = e.target.value; });
      $('inpTrimStart').addEventListener('change', (e) => { s.trimStart = Number(e.target.value) || 0; });
      $('inpTrimEnd').addEventListener('change', (e) => { s.trimEnd = Number(e.target.value) || 0; });
    } else if (item.category === 'video') {
      el.settingsStack.innerHTML = `
        <div class="setting-group">
          <div class="setting-row">
            <span class="setting-title">${escapeHtml(t('set_resolution'))}</span>
            <select class="md-select" id="selVidHeight">
              <option value="0"${s.maxHeight === 0 ? ' selected' : ''}>Source height</option>
              <option value="1080"${s.maxHeight === 1080 ? ' selected' : ''}>1080p Full HD</option>
              <option value="720"${s.maxHeight === 720 ? ' selected' : ''}>720p HD</option>
              <option value="480"${s.maxHeight === 480 ? ' selected' : ''}>480p Compact</option>
            </select>
          </div>
          <div class="setting-row">
            <span class="setting-title">${escapeHtml(t('set_bitrate'))}</span>
            <span class="setting-val" id="valBitrate">${s.bitrateMbps} Mbps</span>
          </div>
          <input type="range" class="md-range" id="rngBitrate" min="2" max="16" value="${s.bitrateMbps}">
          <div class="setting-row">
            <span class="setting-title">${escapeHtml(t('set_clip_limit'))}</span>
            <input type="number" class="md-input md-input-sm" id="inpClipSec" min="1" max="30" value="${s.clipMaxSec}">
          </div>
          <div class="setting-row">
            <span class="setting-title">${escapeHtml(t('set_mute'))}</span>
            <label class="md-switch">
              <input type="checkbox" id="chkMute"${s.mute ? ' checked' : ''}>
              <span class="md-switch-track"></span>
            </label>
          </div>
        </div>
      `;

      $('selVidHeight').addEventListener('change', (e) => { s.maxHeight = Number(e.target.value); });
      $('rngBitrate').addEventListener('input', (e) => {
        s.bitrateMbps = Number(e.target.value);
        $('valBitrate').textContent = `${s.bitrateMbps} Mbps`;
      });
      $('inpClipSec').addEventListener('change', (e) => { s.clipMaxSec = Math.max(1, Number(e.target.value) || 6); });
      $('chkMute').addEventListener('change', (e) => { s.mute = e.target.checked; });
    } else if (item.category === 'data') {
      el.settingsStack.innerHTML = `
        <div class="setting-group">
          <div class="setting-row">
            <span class="setting-title">${escapeHtml(t('set_pretty'))}</span>
            <label class="md-switch">
              <input type="checkbox" id="chkPretty"${s.pretty ? ' checked' : ''}>
              <span class="md-switch-track"></span>
            </label>
          </div>
        </div>
      `;
      $('chkPretty').addEventListener('change', (e) => {
        s.pretty = e.target.checked;
        renderPreviewStage(item);
      });
    } else if (s.target === 'chunks_zip') {
      el.settingsStack.innerHTML = `
        <div class="setting-group">
          <div class="setting-row">
            <span class="setting-title">${escapeHtml(t('set_chunk_size'))}</span>
            <select class="md-select" id="selChunkMb">
              <option value="1"${s.chunkMb === 1 ? ' selected' : ''}>1 MB parts</option>
              <option value="10"${s.chunkMb === 10 ? ' selected' : ''}>10 MB parts</option>
              <option value="50"${s.chunkMb === 50 ? ' selected' : ''}>50 MB parts</option>
              <option value="100"${s.chunkMb === 100 ? ' selected' : ''}>100 MB parts</option>
            </select>
          </div>
        </div>
      `;
      $('selChunkMb').addEventListener('change', (e) => { s.chunkMb = Number(e.target.value); });
    }
  }

  // ------------------------------------------------------------------------
  // Live Debounced Image Preview for Before/After Split Comparator
  // ------------------------------------------------------------------------
  function scheduleImagePreview(item) {
    clearTimeout(state.previewDebounce);
    state.previewDebounce = setTimeout(async () => {
      if (!item.meta.img) return;
      if (item.settings.target === 'pdf' || item.settings.target === 'ico') return;
      try {
        const blob = await renderImageBlob(item);
        if (item.previewUrl) URL.revokeObjectURL(item.previewUrl);
        item.previewBlob = blob;
        item.previewUrl = URL.createObjectURL(blob);
        if (state.selectedId === item.id) {
          const imgEl = $('compareAfterImg');
          const tagEl = $('compareAfterTag');
          if (imgEl) imgEl.src = item.previewUrl;
          if (tagEl) tagEl.textContent = `${item.settings.target.toUpperCase()} · ${formatBytes(blob.size)}`;
        }
      } catch {
        // Ignore transient preview errors
      }
    }, 160);
  }

  async function renderImageBlob(item) {
    const img = item.meta.img || (await loadImage(item.sourceUrl));
    const s = item.settings;
    let w = img.naturalWidth;
    let h = img.naturalHeight;

    if (s.maxDim > 0 && Math.max(w, h) > s.maxDim) {
      const scale = s.maxDim / Math.max(w, h);
      w = Math.max(1, Math.round(w * scale));
      h = Math.max(1, Math.round(h * scale));
    }

    const swap = s.rotate === 90 || s.rotate === 270;
    const canvas = document.createElement('canvas');
    canvas.width = swap ? h : w;
    canvas.height = swap ? w : h;
    const ctx = canvas.getContext('2d');

    if (s.target === 'jpeg' || s.target === 'bmp' || s.target === 'pdf') {
      ctx.fillStyle = '#ffffff';
      ctx.fillRect(0, 0, canvas.width, canvas.height);
    }

    const filters = [];
    if (s.grayscale) filters.push('grayscale(100%)');
    if (s.contrast !== 100) filters.push(`contrast(${s.contrast}%)`);
    if (filters.length > 0) ctx.filter = filters.join(' ');

    ctx.save();
    ctx.translate(canvas.width / 2, canvas.height / 2);
    ctx.rotate((s.rotate * Math.PI) / 180);
    ctx.imageSmoothingEnabled = true;
    ctx.imageSmoothingQuality = 'high';
    ctx.drawImage(img, -w / 2, -h / 2, w, h);
    ctx.restore();

    if (s.target === 'bmp') {
      return E.encodeBMP(ctx.getImageData(0, 0, canvas.width, canvas.height));
    }
    if (s.target === 'ico') {
      return E.encodeICO(canvas);
    }
    if (s.target === 'pdf') {
      const jpegBlob = await new Promise((res) =>
        canvas.toBlob(res, 'image/jpeg', Math.max(0.1, s.quality / 100))
      );
      const jpegBytes = new Uint8Array(await jpegBlob.arrayBuffer());
      return E.encodeImagesToPDF([{ bytes: jpegBytes, width: canvas.width, height: canvas.height }]);
    }

    const mimeMap = {
      webp: 'image/webp',
      jpeg: 'image/jpeg',
      png: 'image/png',
      avif: 'image/avif',
    };
    const mime = mimeMap[s.target] || 'image/webp';
    const q = mime === 'image/png' ? undefined : Math.max(0.05, Math.min(1, s.quality / 100));
    const blob = await new Promise((res) => canvas.toBlob(res, mime, q));
    if (!blob) throw new Error(`Encoder failed for ${mime}.`);
    return blob;
  }

  // ------------------------------------------------------------------------
  // Core Conversion Dispatcher
  // ------------------------------------------------------------------------
  async function convertVideoItem(item) {
    const s = item.settings;
    const target = s.target;

    if (target === 'wav') {
      const ab = await item.file.arrayBuffer();
      const ctx = new (window.AudioContext || window.webkitAudioContext)();
      const decoded = await ctx.decodeAudioData(ab);
      ctx.close().catch(() => {});
      item.progress = 75;
      renderQueue();
      return E.encodeWAV(decoded, 16);
    }

    const video = document.createElement('video');
    video.src = item.sourceUrl;
    video.muted = true;
    video.playsInline = true;
    await new Promise((resolve, reject) => {
      video.onloadedmetadata = resolve;
      video.onerror = () => reject(new Error('Unable to decode video stream.'));
    });

    const srcW = video.videoWidth || 640;
    const srcH = video.videoHeight || 360;
    let outW = srcW;
    let outH = srcH;
    if (s.maxHeight > 0 && srcH > s.maxHeight) {
      const ratio = s.maxHeight / srcH;
      outW = Math.max(2, Math.round(srcW * ratio) & ~1);
      outH = Math.max(2, Math.round(srcH * ratio) & ~1);
    }

    if (target === 'gif' || target === 'frames_zip') {
      const clipDur = Math.min(video.duration || 3, s.clipMaxSec || 6);
      const fps = target === 'gif' ? 10 : 2;
      const frameCount = Math.max(2, Math.min(target === 'gif' ? 60 : 24, Math.floor(clipDur * fps)));
      const gifW = target === 'gif' ? Math.min(outW, 480) : outW;
      const gifH = Math.max(2, Math.round((outH * gifW) / outW));
      const canvas = document.createElement('canvas');
      canvas.width = gifW;
      canvas.height = gifH;
      const ctx = canvas.getContext('2d', { willReadFrequently: true });

      const gifFrames = [];
      const zipEntries = [];

      for (let i = 0; i < frameCount; i++) {
        const ts = (i / Math.max(1, frameCount - 1)) * Math.max(0.1, clipDur - 0.05);
        await new Promise((resolve) => {
          video.onseeked = resolve;
          video.currentTime = ts;
        });
        ctx.drawImage(video, 0, 0, gifW, gifH);
        if (target === 'gif') {
          gifFrames.push(ctx.getImageData(0, 0, gifW, gifH));
        } else {
          const pngBlob = await new Promise((res) => canvas.toBlob(res, 'image/png'));
          zipEntries.push({
            name: `frame_${String(i + 1).padStart(3, '0')}.png`,
            data: new Uint8Array(await pngBlob.arrayBuffer()),
          });
        }
        item.progress = Math.round(((i + 1) / frameCount) * 85);
        updateItemProgress(item);
      }

      if (target === 'gif') {
        return E.encodeGIF(gifFrames, gifW, gifH, Math.round(100 / fps));
      }
      return E.createZip(zipEntries, { compress: true });
    }

    // WebM / MP4 MediaRecorder pipeline
    const canvas = document.createElement('canvas');
    canvas.width = outW;
    canvas.height = outH;
    const ctx = canvas.getContext('2d');
    const stream = canvas.captureStream(s.fps || 24);

    if (!s.mute && video.captureStream) {
      try {
        video.muted = false;
        const vStream = video.captureStream();
        vStream.getAudioTracks().forEach((tr) => stream.addTrack(tr));
      } catch {
        video.muted = true;
      }
    }

    const mime =
      target === 'mp4' && CAPS.canMp4Rec
        ? 'video/mp4'
        : CAPS.canVp9
          ? 'video/webm;codecs=vp9,opus'
          : 'video/webm;codecs=vp8,opus';

    const chunks = [];
    const rec = new MediaRecorder(stream, {
      mimeType: mime,
      videoBitsPerSecond: (s.bitrateMbps || 6) * 1_000_000,
    });
    rec.ondataavailable = (e) => {
      if (e.data && e.data.size > 0) chunks.push(e.data);
    };

    const done = new Promise((resolve) => {
      rec.onstop = () => resolve(new Blob(chunks, { type: mime }));
    });

    rec.start(250);
    video.currentTime = 0;
    await video.play();

    const drawLoop = () => {
      if (video.ended || video.paused) return;
      ctx.drawImage(video, 0, 0, outW, outH);
      if (video.duration > 0) {
        item.progress = Math.min(95, Math.round((video.currentTime / video.duration) * 100));
        updateItemProgress(item);
      }
      requestAnimationFrame(drawLoop);
    };
    drawLoop();

    await new Promise((resolve) => {
      video.onended = resolve;
    });
    if (rec.state !== 'inactive') rec.stop();
    return done;
  }

  async function convertItem(item) {
    await ensureEngines();
    probeCanvasCodecs();
    item.status = 'working';
    item.progress = 12;
    item.errorMsg = '';
    renderQueue();

    try {
      let outBlob;
      const formats = FORMATS_BY_CAT[item.category] || FORMATS_BY_CAT.binary;
      const fmt = formats.find((f) => f.id === item.settings.target) || formats[0];
      const base = stripExt(item.name);

      if (item.category === 'image') {
        item.progress = 45;
        updateItemProgress(item);
        outBlob = await renderImageBlob(item);
      } else if (item.category === 'audio') {
        if (!item.meta.audioBuffer) {
          const ab = await item.file.arrayBuffer();
          const ctx = new (window.AudioContext || window.webkitAudioContext)();
          item.meta.audioBuffer = await ctx.decodeAudioData(ab);
          ctx.close().catch(() => {});
        }
        item.progress = 35;
        updateItemProgress(item);
        const processed = await E.processAudioBuffer(item.meta.audioBuffer, item.settings);
        item.progress = 72;
        updateItemProgress(item);

        if (item.settings.target === 'wav16') outBlob = E.encodeWAV(processed, 16);
        else if (item.settings.target === 'wav24') outBlob = E.encodeWAV(processed, 24);
        else if (item.settings.target === 'wav32') outBlob = E.encodeWAV(processed, 32);
        else if (item.settings.target === 'aiff') outBlob = E.encodeAIFF(processed, 16);
        else if (item.settings.target === 'opus') {
          outBlob = await E.encodeAudioWebM(processed, (pct) => {
            item.progress = pct;
            updateItemProgress(item);
          });
        }
      } else if (item.category === 'video') {
        outBlob = await convertVideoItem(item);
      } else if (item.category === 'archive') {
        if (item.settings.target === 'chunks_zip') {
          outBlob = await E.splitFileToChunkZip(
            item.file,
            (item.settings.chunkMb || 10) * 1024 * 1024,
            (pct) => {
              item.progress = pct;
              updateItemProgress(item);
            }
          );
        } else {
          const entries = item.meta.zipEntries || E.parseZip(await item.file.arrayBuffer());
          const newEntries = [];
          for (const entry of entries) {
            if (entry.isDir) continue;
            const blob = await E.extractZipEntry(item.meta.zipBuffer, entry);
            newEntries.push({ name: entry.name, data: blob });
          }
          outBlob = await E.createZip(newEntries, { compress: true });
        }
      } else if (item.category === 'data') {
        if (item.meta.parsedData === undefined) {
          const text = await item.file.text();
          item.meta.sourceFormat = E.detectDataFormat(item.name, text);
          item.meta.parsedData = E.parseData(text, item.meta.sourceFormat);
        }
        const serialized = E.serializeData(item.meta.parsedData, item.settings.target, {
          pretty: item.settings.pretty,
        });
        outBlob = new Blob([serialized], { type: fmt.mime });
      } else {
        // Binary
        if (item.settings.target === 'zip') {
          outBlob = await E.createZip([{ name: item.name, data: item.file }], { compress: true });
        } else if (item.settings.target === 'chunks_zip') {
          outBlob = await E.splitFileToChunkZip(
            item.file,
            (item.settings.chunkMb || 10) * 1024 * 1024,
            (pct) => {
              item.progress = pct;
              updateItemProgress(item);
            }
          );
        } else {
          const ab = await item.file.arrayBuffer();
          const u8 = new Uint8Array(ab);
          let bin = '';
          const step = 0x8000;
          for (let i = 0; i < u8.length; i += step) {
            bin += String.fromCharCode.apply(null, u8.subarray(i, i + step));
          }
          outBlob = new Blob([btoa(bin)], { type: 'text/plain' });
        }
      }

      if (item.outputUrl) URL.revokeObjectURL(item.outputUrl);
      item.outputBlob = outBlob;
      item.outputUrl = URL.createObjectURL(outBlob);
      item.outputName = `${base}.${fmt.ext}`;
      item.status = 'done';
      item.progress = 100;
      renderQueue();
      updateStats();
      if (state.selectedId === item.id) renderInspector();
      showSnackbar(`${t('converted_ok')}: ${item.outputName} (${formatBytes(outBlob.size)})`);
    } catch (err) {
      item.status = 'error';
      item.progress = 100;
      item.errorMsg = err.message || 'Conversion failed';
      renderQueue();
      updateStats();
      showSnackbar(item.errorMsg, 'error');
    }
  }

  async function convertAllItems() {
    for (const item of state.items) {
      await convertItem(item);
    }
  }

  // ------------------------------------------------------------------------
  // Batch Operations: Download Outputs ZIP, Pack Raw ZIP, Merge Images PDF
  // ------------------------------------------------------------------------
  async function downloadOutputsAsZip() {
    await ensureEngines();
    const done = state.items.filter((it) => it.outputBlob);
    if (done.length === 0) {
      showSnackbar('Convert files first before exporting a batch ZIP.', 'info');
      return;
    }
    const zipBlob = await E.createZip(
      done.map((it) => ({ name: it.outputName, data: it.outputBlob })),
      { compress: true }
    );
    triggerDownload(zipBlob, `akami_outputs_${Date.now()}.zip`);
    showSnackbar(`Exported ${done.length} outputs to ZIP (${formatBytes(zipBlob.size)})`);
  }

  async function packRawQueueAsZip() {
    if (state.items.length === 0) return;
    await ensureEngines();
    const zipBlob = await E.createZip(
      state.items.map((it) => ({ name: it.name, data: it.file })),
      { compress: true }
    );
    triggerDownload(zipBlob, `akami_archive_${Date.now()}.zip`);
    showSnackbar(`Archived ${state.items.length} files (${formatBytes(zipBlob.size)})`);
  }

  async function mergeQueuedImagesToPdf() {
    const images = state.items.filter((it) => it.category === 'image');
    if (images.length === 0) {
      showSnackbar('Add at least one image to merge into a PDF.', 'info');
      return;
    }
    await ensureEngines();
    const jpegPages = [];
    for (const it of images) {
      const img = it.meta.img || (await loadImage(it.sourceUrl));
      const c = document.createElement('canvas');
      c.width = img.naturalWidth;
      c.height = img.naturalHeight;
      const ctx = c.getContext('2d');
      ctx.fillStyle = '#ffffff';
      ctx.fillRect(0, 0, c.width, c.height);
      ctx.drawImage(img, 0, 0);
      const blob = await new Promise((res) => c.toBlob(res, 'image/jpeg', 0.9));
      jpegPages.push({
        bytes: new Uint8Array(await blob.arrayBuffer()),
        width: c.width,
        height: c.height,
      });
    }
    const pdfBlob = E.encodeImagesToPDF(jpegPages);
    triggerDownload(pdfBlob, `akami_bundle_${images.length}p.pdf`);
    showSnackbar(`Created ${images.length}-page PDF (${formatBytes(pdfBlob.size)})`);
  }

  // ------------------------------------------------------------------------
  // Presets View
  // ------------------------------------------------------------------------
  const PRESETS = [
    {
      id: 'web-4k-webp',
      category: 'image',
      icon: 'photo_size_select_large',
      color: 'icon-teal',
      title: 'Web Delivery · WebP 84%',
      titleRu: 'Веб-доставка · WebP 84%',
      desc: 'Optimal quality-to-size curve for hero banners, high-DPI photography, and CDN assets. Strips EXIF automatically.',
      descRu: 'Оптимальный баланс качества и веса для фотографий, баннеров и CDN с автоматической очисткой EXIF.',
      specs: ['image/webp', 'Q84', 'Max 2560px', 'Strip EXIF'],
      apply: { target: 'webp', quality: 84, maxDim: 2560, grayscale: false, contrast: 100 },
    },
    {
      id: 'print-pdf',
      category: 'image',
      icon: 'picture_as_pdf',
      color: 'icon-blue',
      title: 'Print-Ready PDF 1.4',
      titleRu: 'Печатный PDF 1.4',
      desc: 'Embeds high-quality DCT image streams into portable vector-bounded PDF pages without external services.',
      descRu: 'Упаковывает изображения высокого качества в стандартный документ PDF 1.4 без сторонних сервисов.',
      specs: ['application/pdf', 'Q92', 'Original Res'],
      apply: { target: 'pdf', quality: 92, maxDim: 0, grayscale: false, contrast: 100 },
    },
    {
      id: 'studio-wav24',
      category: 'audio',
      icon: 'graphic_eq',
      color: 'icon-indigo',
      title: 'Studio Master · 24-bit / 48 kHz',
      titleRu: 'Студийный мастер · 24-бит / 48 кГц',
      desc: 'Broadcast-ready uncompressed 24-bit PCM WAV resampled to 48 kHz with -1.0 dBFS true-peak headroom.',
      descRu: 'Несжатый 24-битный PCM WAV с ресемплингом в 48 кГц и нормализацией пиков до -1.0 dBFS.',
      specs: ['PCM s24le', '48 kHz', 'Stereo', '-1 dBFS'],
      apply: { target: 'wav24', sampleRate: 48000, channels: 'stereo', normalizeDb: '-1' },
    },
    {
      id: 'voice-mono',
      category: 'audio',
      icon: 'mic',
      color: 'icon-indigo',
      title: 'Podcast & Speech · 16 kHz Mono',
      titleRu: 'Подкаст и речь · 16 кГц Моно',
      desc: 'Downmixes multi-channel recordings to mono 16 kHz PCM for compact archival or speech-to-text ingestion.',
      descRu: 'Сведение в моно 16 кГц для компактного хранения или распознавания речи.',
      specs: ['PCM s16le', '16 kHz', 'Mono 1.0', '-3 dBFS'],
      apply: { target: 'wav16', sampleRate: 16000, channels: 'mono', normalizeDb: '-3' },
    },
    {
      id: 'video-vp9',
      category: 'video',
      icon: 'movie_filter',
      color: 'icon-blue',
      title: 'WebM VP9 · 720p Streaming',
      titleRu: 'WebM VP9 · 720p Поток',
      desc: 'Balanced 6 Mbps WebM video transcode ideal for documentation clips, bug captures, and web embeds.',
      descRu: 'Сбалансированный WebM 6 Мбит/с для демонстраций, скринкастов и веб-плееров.',
      specs: ['VP9 + Opus', '720p', '6 Mbps', '24 fps'],
      apply: { target: 'webm', maxHeight: 720, bitrateMbps: 6, fps: 24, mute: false },
    },
    {
      id: 'video-gif',
      category: 'video',
      icon: 'gif_box',
      color: 'icon-amber',
      title: 'Looping GIF89a Preview',
      titleRu: 'Зацикленный GIF89a',
      desc: 'Pure-JS LZW animated GIF with ordered Bayer dithering and infinite Netscape 2.0 loop metadata.',
      descRu: 'Анимированный GIF с дизерингом Байера и встроенным LZW-кодировщиком.',
      specs: ['GIF89a LZW', '480px', '10 fps', 'Loop ∞'],
      apply: { target: 'gif', maxHeight: 480, clipMaxSec: 6 },
    },
    {
      id: 'dataset-json',
      category: 'data',
      icon: 'data_object',
      color: 'icon-teal',
      title: 'Normalized Pretty JSON',
      titleRu: 'Нормализованный JSON',
      desc: 'Converts CSV, TSV, YAML, or XML tables into typed JSON arrays with automatic numeric & boolean inference.',
      descRu: 'Преобразует CSV, TSV, YAML и XML в структурированный JSON с типизацией чисел и флагов.',
      specs: ['application/json', '2-space indent', 'Auto-typed'],
      apply: { target: 'json', pretty: true },
    },
    {
      id: 'chunk-split',
      category: 'binary',
      icon: 'splitscreen',
      color: 'icon-amber',
      title: 'Deterministic 10 MB Chunk Pack',
      titleRu: 'Чанк-пакет по 10 МБ + SHA-256',
      desc: 'Splits heavy assets into 10 MB verified binary parts accompanied by a SHA-256 / CRC-32 JSON manifest.',
      descRu: 'Разбивает крупные файлы на части по 10 МБ с полным SHA-256 и CRC-32 манифестом.',
      specs: ['Store ZIP', '10 MB parts', 'SHA-256 manifest'],
      apply: { target: 'chunks_zip', chunkMb: 10 },
    },
  ];

  function renderPresets() {
    el.presetsGrid.innerHTML = '';
    for (const p of PRESETS) {
      const card = document.createElement('article');
      card.className = 'preset-card';
      const title = state.lang === 'ru' ? p.titleRu : p.title;
      const desc = state.lang === 'ru' ? p.descRu : p.desc;
      card.innerHTML = `
        <div>
          <div class="preset-top">
            <span class="material-symbols-rounded preset-icon ${p.color}" aria-hidden="true">${p.icon}</span>
            <span class="tonal-badge ${CAT_META[p.category].badge}">${p.category.toUpperCase()}</span>
          </div>
          <h3>${escapeHtml(title)}</h3>
          <p>${escapeHtml(desc)}</p>
        </div>
        <div>
          <div class="preset-specs" style="margin-bottom:14px">
            ${p.specs.map((sp) => `<span class="preset-spec-chip">${escapeHtml(sp)}</span>`).join('')}
          </div>
          <button type="button" class="md-btn md-btn-tonal md-btn-sm" style="width:100%">
            <span class="material-symbols-rounded" aria-hidden="true">bolt</span>
            <span>${escapeHtml(t('apply_preset'))}</span>
          </button>
        </div>
      `;
      card.querySelector('button').addEventListener('click', () => {
        let updated = 0;
        for (const it of state.items) {
          if (it.category === p.category || (p.category === 'binary' && it.category === 'archive')) {
            Object.assign(it.settings, p.apply);
            resetItemOutput(it);
            updated++;
          }
        }
        switchView('workspace');
        renderQueue();
        renderInspector();
        if (updated > 0) {
          showSnackbar(`Applied "${title}" to ${updated} queued file(s)`);
        } else {
          showSnackbar(`Preset "${title}" ready — drop ${p.category} files to use it`, 'info');
        }
      });
      el.presetsGrid.appendChild(card);
    }
  }

  // ------------------------------------------------------------------------
  // Formats Matrix View
  // ------------------------------------------------------------------------
  function getFormatMatrix() {
    return [
      { ext: 'WEBP', cat: 'image', mime: 'image/webp', dir: 'Read / Write', engine: 'Canvas 2D WebP', ok: CAPS.canWebP },
      { ext: 'AVIF', cat: 'image', mime: 'image/avif', dir: 'Read / Write', engine: 'Browser AV1 Image', ok: CAPS.canAvif },
      { ext: 'PNG', cat: 'image', mime: 'image/png', dir: 'Read / Write', engine: 'Lossless Deflate PNG', ok: true },
      { ext: 'JPEG', cat: 'image', mime: 'image/jpeg', dir: 'Read / Write', engine: 'Baseline DCT JPEG', ok: true },
      { ext: 'BMP', cat: 'image', mime: 'image/bmp', dir: 'Read / Write', engine: 'Akami 24-bit Writer', ok: true },
      { ext: 'ICO', cat: 'image', mime: 'image/x-icon', dir: 'Write (Multi-res)', engine: 'Akami 16–128px PNG ICO', ok: true },
      { ext: 'PDF', cat: 'image', mime: 'application/pdf', dir: 'Write (Multi-page)', engine: 'Akami PDF 1.4 Writer', ok: true },
      { ext: 'SVG', cat: 'image', mime: 'image/svg+xml', dir: 'Read → Raster', engine: 'Browser SVG Rasterizer', ok: true },
      { ext: 'WAV', cat: 'audio', mime: 'audio/wav', dir: 'Read / Write', engine: 'PCM 16/24-bit + 32f Writer', ok: true },
      { ext: 'AIFF', cat: 'audio', mime: 'audio/aiff', dir: 'Write', engine: 'Akami Big-Endian AIFF', ok: true },
      { ext: 'OPUS', cat: 'audio', mime: 'audio/webm;codecs=opus', dir: 'Read / Write', engine: 'WebAudio + MediaRecorder', ok: CAPS.canOpus },
      { ext: 'MP3 / FLAC', cat: 'audio', mime: 'audio/mpeg, audio/flac', dir: 'Read → PCM/Opus', engine: 'WebAudio AudioContext', ok: true },
      { ext: 'WEBM', cat: 'video', mime: 'video/webm', dir: 'Read / Write', engine: 'VP9 / VP8 Stream Encoder', ok: CAPS.canVp9 || CAPS.canVp8 },
      { ext: 'MP4', cat: 'video', mime: 'video/mp4', dir: CAPS.canMp4Rec ? 'Read / Write' : 'Read → WebM/GIF', engine: 'HTML5 Media Pipeline', ok: true },
      { ext: 'GIF', cat: 'video', mime: 'image/gif', dir: 'Read / Write', engine: 'Akami GIF89a LZW Writer', ok: true },
      { ext: 'ZIP', cat: 'archive', mime: 'application/zip', dir: 'Read / Write / Extract', engine: CAPS.canDeflate ? 'Native Deflate-Raw + CRC32' : 'Store PKZIP + CRC32', ok: true },
      { ext: 'JSON', cat: 'data', mime: 'application/json', dir: 'Read / Write', engine: 'Typed JSON Serializer', ok: true },
      { ext: 'CSV / TSV', cat: 'data', mime: 'text/csv', dir: 'Read / Write', engine: 'RFC 4180 Delimited Parser', ok: true },
      { ext: 'YAML', cat: 'data', mime: 'application/yaml', dir: 'Read / Write', engine: 'Structured YAML Engine', ok: true },
      { ext: 'XML / HTML', cat: 'data', mime: 'application/xml', dir: 'Read / Write', engine: 'DOM XML & Table Emitter', ok: true },
    ];
  }

  let activeFormatCat = 'all';

  function renderFormatsTable() {
    const q = (el.formatSearch.value || '').trim().toLowerCase();
    const rows = getFormatMatrix().filter((f) => {
      if (activeFormatCat !== 'all' && f.cat !== activeFormatCat) return false;
      if (q && !`${f.ext} ${f.cat} ${f.mime} ${f.engine}`.toLowerCase().includes(q)) return false;
      return true;
    });

    el.formatsTableBody.innerHTML = rows
      .map((f) => {
        const cat = CAT_META[f.cat] || CAT_META.binary;
        const badge = f.ok
          ? `<span class="support-pill support-yes"><span class="material-symbols-rounded" style="font-size:15px">check_circle</span>Ready</span>`
          : `<span class="support-pill support-partial"><span class="material-symbols-rounded" style="font-size:15px">info</span>Fallback</span>`;
        return `
          <tr>
            <td><span class="fmt-ext">${escapeHtml(f.ext)}</span></td>
            <td><span class="tonal-badge ${cat.badge}">${f.cat.toUpperCase()}</span></td>
            <td><code>${escapeHtml(f.mime)}</code></td>
            <td>${escapeHtml(f.dir)}</td>
            <td>${escapeHtml(f.engine)}</td>
            <td>${badge}</td>
          </tr>
        `;
      })
      .join('');
  }

  // ------------------------------------------------------------------------
  // CLI & API Dynamic Host Snippets
  // ------------------------------------------------------------------------
  function renderApiDocs() {
    const origin =
      window.location.protocol.startsWith('http') && window.location.host
        ? window.location.origin
        : 'https://media.example.org';
    const host = window.location.host || 'media.example.org';

    el.footerHost.textContent = host;

    $('codeCurlExample').textContent =
`# Stream a multi-gigabyte media file in HTTP/2 chunks with SHA-256 integrity
FILE="render_master_4k.mov"
SHA=$(sha256sum "$FILE" | awk '{print $1}')

curl --http2 -X POST "${origin}/api/v2/jobs/transcode" \\
  -H "Authorization: Bearer $AKAMI_TOKEN" \\
  -H "X-Content-SHA256: $SHA" \\
  -F "preset=vp9-1080p-hq" \\
  -F "audio_pcm=24bit-48khz" \\
  -F "source=@$FILE" \\
  --output "render_master_1080p.webm"`;

    $('codeCliExample').textContent =
`# Batch-convert an entire RAW/PNG studio shoot to lossless WebP & archive
akami-cli sync ./captures/ \\
  --endpoint "${origin}" \\
  --format webp --quality 86 --max-dim 3840 \\
  --workers 8 --chunk-size 64M \\
  --verify-sha256 \\
  --output ./dist/web-assets/`;

    $('codeManifestExample').textContent = JSON.stringify(
      {
        schema: 'akami.chunk.v1',
        source: {
          name: 'studio_raw_capture_04.mov',
          size: 4294967296,
          sha256: 'e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855',
        },
        chunkSize: 104857600,
        totalParts: 41,
        parts: [
          { index: 1, file: 'studio_raw_capture_04.mov.part001', offset: 0, size: 104857600, crc32: '9a4f10c2' },
          { index: 2, file: 'studio_raw_capture_04.mov.part002', offset: 104857600, size: 104857600, crc32: '3d81e7b0' },
        ],
      },
      null,
      2
    );
  }

  // ------------------------------------------------------------------------
  // Event Wiring
  // ------------------------------------------------------------------------
  function initEvents() {
    // Navigation pills + bottom nav + brand link
    document.querySelectorAll('[data-nav]').forEach((btn) => {
      btn.addEventListener('click', (e) => {
        e.preventDefault();
        switchView(btn.getAttribute('data-nav'));
      });
    });

    // Theme & Language
    el.themeToggle.addEventListener('click', () => {
      applyTheme(state.theme === 'dark' ? 'light' : 'dark');
      const sel = getSelectedItem();
      if (sel && sel.category === 'audio' && sel.meta.audioBuffer) {
        const cvs = $('waveformCanvas');
        if (cvs) drawWaveform(cvs, sel.meta.audioBuffer);
      }
    });

    el.langToggle.addEventListener('click', () => {
      applyLanguage(state.lang === 'en' ? 'ru' : 'en');
    });

    // File picking
    el.btnPickFiles.addEventListener('click', () => el.fileInput.click());
    el.dropzone.addEventListener('click', () => el.fileInput.click());
    el.dropzone.addEventListener('keydown', (e) => {
      if (e.key === 'Enter' || e.key === ' ') {
        e.preventDefault();
        el.fileInput.click();
      }
    });
    el.fileInput.addEventListener('change', (e) => {
      addFiles(e.target.files);
      el.fileInput.value = '';
    });

    // Sample bundle button
    el.btnLoadSamples.addEventListener('click', async () => {
      el.btnLoadSamples.disabled = true;
      try {
        await ensureEngines();
        const [imgFile, audioFile, csvFile] = await Promise.all([
          E.generateSampleImage(),
          Promise.resolve(E.generateSampleAudio()),
          Promise.resolve(E.generateSampleCsv()),
        ]);
        await addFiles([imgFile, audioFile, csvFile]);
        showSnackbar(t('samples_loaded'));
      } catch (err) {
        showSnackbar(err.message, 'error');
      } finally {
        el.btnLoadSamples.disabled = false;
      }
    });

    // Drag & Drop anywhere on window
    let dragDepth = 0;
    window.addEventListener('dragenter', (e) => {
      if (e.dataTransfer && Array.from(e.dataTransfer.types).includes('Files')) {
        dragDepth++;
        el.dragOverlay.classList.add('is-visible');
        el.dropzone.classList.add('is-dragover');
      }
    });
    window.addEventListener('dragover', (e) => {
      e.preventDefault();
    });
    window.addEventListener('dragleave', () => {
      dragDepth = Math.max(0, dragDepth - 1);
      if (dragDepth === 0) {
        el.dragOverlay.classList.remove('is-visible');
        el.dropzone.classList.remove('is-dragover');
      }
    });
    window.addEventListener('drop', (e) => {
      e.preventDefault();
      dragDepth = 0;
      el.dragOverlay.classList.remove('is-visible');
      el.dropzone.classList.remove('is-dragover');
      if (e.dataTransfer && e.dataTransfer.files && e.dataTransfer.files.length > 0) {
        switchView('workspace');
        addFiles(e.dataTransfer.files);
      }
    });

    // Clipboard Paste (Ctrl+V screenshots/files)
    window.addEventListener('paste', (e) => {
      if (e.clipboardData && e.clipboardData.files && e.clipboardData.files.length > 0) {
        switchView('workspace');
        addFiles(e.clipboardData.files);
        showSnackbar('Added file from clipboard');
      }
    });

    // Queue category filter chips
    $('queueFilters').addEventListener('click', (e) => {
      const chip = e.target.closest('[data-filter]');
      if (!chip) return;
      state.activeFilter = chip.dataset.filter;
      $('queueFilters').querySelectorAll('.filter-chip').forEach((c) => {
        c.classList.toggle('is-selected', c === chip);
      });
      renderQueue();
    });

    // Split button & dropdown menu
    el.btnConvertAll.addEventListener('click', convertAllItems);
    el.btnBatchMenu.addEventListener('click', (e) => {
      e.stopPropagation();
      const open = el.batchMenu.classList.toggle('is-open');
      el.btnBatchMenu.setAttribute('aria-expanded', String(open));
    });
    document.addEventListener('click', () => {
      el.batchMenu.classList.remove('is-open');
      el.btnBatchMenu.setAttribute('aria-expanded', 'false');
    });

    $('actDownloadZip').addEventListener('click', downloadOutputsAsZip);
    $('actPackRawZip').addEventListener('click', packRawQueueAsZip);
    $('actMergePdf').addEventListener('click', mergeQueuedImagesToPdf);
    $('actClearQueue').addEventListener('click', clearQueue);

    // Inspector actions
    el.btnConvertSelected.addEventListener('click', () => {
      const item = getSelectedItem();
      if (item) convertItem(item);
    });
    el.btnDownloadSelected.addEventListener('click', () => {
      const item = getSelectedItem();
      if (item && item.outputBlob) triggerDownload(item.outputBlob, item.outputName);
    });
    el.btnHashSelected.addEventListener('click', async () => {
      const item = getSelectedItem();
      if (!item) return;
      await ensureEngines();
      el.checksumBox.hidden = false;
      el.hashSha256.textContent = 'Computing...';
      el.hashCrc32.textContent = 'Computing...';
      item.hashes = await E.computeHashes(item.outputBlob || item.file);
      el.hashSha256.textContent = item.hashes.sha256;
      el.hashCrc32.textContent = item.hashes.crc32;
      showSnackbar('SHA-256 & CRC-32 computed');
    });

    // Copy buttons (hashes + API code snippets)
    document.addEventListener('click', (e) => {
      const copyTargetBtn = e.target.closest('[data-copy-target]');
      if (copyTargetBtn) {
        const targetEl = $(copyTargetBtn.dataset.copyTarget);
        if (targetEl) {
          navigator.clipboard.writeText(targetEl.textContent).then(() => showSnackbar(t('copied')));
        }
        return;
      }
      const copyCodeBtn = e.target.closest('.copy-code-btn');
      if (copyCodeBtn) {
        const code = copyCodeBtn.closest('.code-block').querySelector('code');
        if (code) {
          navigator.clipboard.writeText(code.textContent).then(() => showSnackbar(t('copied')));
        }
      }
    });

    // Formats filter & search
    el.formatSearch.addEventListener('input', renderFormatsTable);
    $('formatCatFilter').addEventListener('click', (e) => {
      const chip = e.target.closest('[data-fcat]');
      if (!chip) return;
      activeFormatCat = chip.dataset.fcat;
      $('formatCatFilter').querySelectorAll('.filter-chip').forEach((c) => {
        c.classList.toggle('is-selected', c === chip);
      });
      renderFormatsTable();
    });
  }

  // ------------------------------------------------------------------------
  // Bootstrap
  // ------------------------------------------------------------------------
  function init() {
    applyTheme(state.theme);
    applyLanguage(state.lang);
    el.footerHost.textContent = window.location.host || 'media.example.org';
    initEvents();
    updateStats();
    renderQueue();
    renderInspector();

    const codecSummary = [
      CAPS.canWebP ? 'WebP' : null,
      CAPS.canVp9 ? 'VP9' : null,
      CAPS.canDeflate ? 'Deflate' : null,
    ]
      .filter(Boolean)
      .join(' · ');
    if (codecSummary) {
      el.engineStatusText.textContent = codecSummary;
    }
  }

  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', init);
  } else {
    init();
  }
})();
