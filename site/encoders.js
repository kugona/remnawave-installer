/* ==========================================================================
   Akami Converter — Native Browser Binary Encoders, Decoders & Data Engines
   Zero external dependencies. Pure Web APIs + binary format writers.
   ========================================================================== */

window.AkamiEngines = (() => {
  'use strict';

  const textEncoder = new TextEncoder();
  const textDecoder = new TextDecoder('utf-8');

  // ------------------------------------------------------------------------
  // IEEE 802.3 CRC-32 & WebCrypto SHA-256
  // ------------------------------------------------------------------------
  const CRC_TABLE = new Uint32Array(256);
  for (let i = 0; i < 256; i++) {
    let c = i;
    for (let k = 0; k < 8; k++) {
      c = (c & 1) ? (0xedb88320 ^ (c >>> 1)) : (c >>> 1);
    }
    CRC_TABLE[i] = c >>> 0;
  }

  function crc32(bytes) {
    let crc = 0xffffffff;
    for (let i = 0; i < bytes.length; i++) {
      crc = CRC_TABLE[(crc ^ bytes[i]) & 0xff] ^ (crc >>> 8);
    }
    return (crc ^ 0xffffffff) >>> 0;
  }

  function toHex32(num) {
    return (num >>> 0).toString(16).padStart(8, '0');
  }

  async function sha256Hex(buffer) {
    if (window.crypto && window.crypto.subtle) {
      const digest = await window.crypto.subtle.digest('SHA-256', buffer);
      return Array.from(new Uint8Array(digest))
        .map((b) => b.toString(16).padStart(2, '0'))
        .join('');
    }
    return 'unavailable (requires secure context)';
  }

  async function computeHashes(blob) {
    const ab = await blob.arrayBuffer();
    const u8 = new Uint8Array(ab);
    const [sha256] = await Promise.all([sha256Hex(ab)]);
    return {
      sha256,
      crc32: toHex32(crc32(u8)),
    };
  }

  // ------------------------------------------------------------------------
  // Native Deflate-Raw Helper
  // ------------------------------------------------------------------------
  async function deflateRaw(u8) {
    if (typeof CompressionStream === 'undefined') return null;
    try {
      const cs = new CompressionStream('deflate-raw');
      const writer = cs.writable.getWriter();
      writer.write(u8);
      writer.close();
      const out = await new Response(cs.readable).arrayBuffer();
      return new Uint8Array(out);
    } catch {
      return null;
    }
  }

  async function inflateRaw(u8) {
    if (typeof DecompressionStream === 'undefined') {
      throw new Error('DecompressionStream is not supported in this browser.');
    }
    const ds = new DecompressionStream('deflate-raw');
    const writer = ds.writable.getWriter();
    writer.write(u8);
    writer.close();
    const out = await new Response(ds.readable).arrayBuffer();
    return new Uint8Array(out);
  }

  // ------------------------------------------------------------------------
  // ZIP Archive Engine (Standard PKZIP Writer & Reader)
  // ------------------------------------------------------------------------
  function dosDateTime(date = new Date()) {
    const time =
      ((date.getHours() & 0x1f) << 11) |
      ((date.getMinutes() & 0x3f) << 5) |
      ((date.getSeconds() >> 1) & 0x1f);
    const dosDate =
      (((Math.max(date.getFullYear(), 1980) - 1980) & 0x7f) << 9) |
      (((date.getMonth() + 1) & 0x0f) << 5) |
      (date.getDate() & 0x1f);
    return { time, dosDate };
  }

  async function createZip(entries, options = {}) {
    const compress = options.compress !== false;
    const localParts = [];
    const centralParts = [];
    let offset = 0;
    const { time, dosDate } = dosDateTime();

    for (const entry of entries) {
      const nameBytes = textEncoder.encode(entry.name);
      const rawBytes =
        entry.data instanceof Uint8Array
          ? entry.data
          : new Uint8Array(await entry.data.arrayBuffer());
      const crc = crc32(rawBytes);

      let payload = rawBytes;
      let method = 0;
      if (compress && rawBytes.length > 64) {
        const deflated = await deflateRaw(rawBytes);
        if (deflated && deflated.length < rawBytes.length) {
          payload = deflated;
          method = 8;
        }
      }

      // Local File Header (30 bytes + filename)
      const localHeader = new Uint8Array(30 + nameBytes.length);
      const lv = new DataView(localHeader.buffer);
      lv.setUint32(0, 0x04034b50, true);
      lv.setUint16(4, 20, true);          // version needed
      lv.setUint16(6, 0x0800, true);      // UTF-8 flag
      lv.setUint16(8, method, true);
      lv.setUint16(10, time, true);
      lv.setUint16(12, dosDate, true);
      lv.setUint32(14, crc, true);
      lv.setUint32(18, payload.length, true);
      lv.setUint32(22, rawBytes.length, true);
      lv.setUint16(26, nameBytes.length, true);
      lv.setUint16(28, 0, true);
      localHeader.set(nameBytes, 30);

      // Central Directory Header (46 bytes + filename)
      const centralHeader = new Uint8Array(46 + nameBytes.length);
      const cv = new DataView(centralHeader.buffer);
      cv.setUint32(0, 0x02014b50, true);
      cv.setUint16(4, 20, true);          // version made by
      cv.setUint16(6, 20, true);          // version needed
      cv.setUint16(8, 0x0800, true);      // UTF-8 flag
      cv.setUint16(10, method, true);
      cv.setUint16(12, time, true);
      cv.setUint16(14, dosDate, true);
      cv.setUint32(16, crc, true);
      cv.setUint32(20, payload.length, true);
      cv.setUint32(24, rawBytes.length, true);
      cv.setUint16(28, nameBytes.length, true);
      cv.setUint16(30, 0, true);
      cv.setUint16(32, 0, true);
      cv.setUint16(34, 0, true);
      cv.setUint16(36, 0, true);
      cv.setUint32(38, 0, true);
      cv.setUint32(42, offset, true);
      centralHeader.set(nameBytes, 46);

      localParts.push(localHeader, payload);
      centralParts.push(centralHeader);
      offset += localHeader.length + payload.length;
    }

    const centralSize = centralParts.reduce((s, p) => s + p.length, 0);
    const eocd = new Uint8Array(22);
    const ev = new DataView(eocd.buffer);
    ev.setUint32(0, 0x06054b50, true);
    ev.setUint16(4, 0, true);
    ev.setUint16(6, 0, true);
    ev.setUint16(8, entries.length, true);
    ev.setUint16(10, entries.length, true);
    ev.setUint32(12, centralSize, true);
    ev.setUint32(16, offset, true);
    ev.setUint16(20, 0, true);

    return new Blob([...localParts, ...centralParts, eocd], {
      type: 'application/zip',
    });
  }

  function parseZip(arrayBuffer) {
    const u8 = new Uint8Array(arrayBuffer);
    const dv = new DataView(arrayBuffer);

    // Search backwards for End of Central Directory signature
    let eocdOffset = -1;
    const minPos = Math.max(0, u8.length - 65557);
    for (let i = u8.length - 22; i >= minPos; i--) {
      if (dv.getUint32(i, true) === 0x06054b50) {
        eocdOffset = i;
        break;
      }
    }
    if (eocdOffset < 0) {
      throw new Error('Invalid ZIP archive: End of Central Directory not found.');
    }

    const totalEntries = dv.getUint16(eocdOffset + 10, true);
    const cdOffset = dv.getUint32(eocdOffset + 16, true);
    const entries = [];
    let pos = cdOffset;

    for (let i = 0; i < totalEntries && pos + 46 <= u8.length; i++) {
      if (dv.getUint32(pos, true) !== 0x02014b50) break;
      const method = dv.getUint16(pos + 10, true);
      const entryCrc = dv.getUint32(pos + 16, true);
      const compSize = dv.getUint32(pos + 20, true);
      const uncompSize = dv.getUint32(pos + 24, true);
      const nameLen = dv.getUint16(pos + 28, true);
      const extraLen = dv.getUint16(pos + 30, true);
      const commentLen = dv.getUint16(pos + 32, true);
      const localHeaderOffset = dv.getUint32(pos + 42, true);
      const name = textDecoder.decode(u8.subarray(pos + 46, pos + 46 + nameLen));

      entries.push({
        name,
        method,
        crc32: toHex32(entryCrc),
        compressedSize: compSize,
        uncompressedSize: uncompSize,
        localHeaderOffset,
        isDir: name.endsWith('/'),
      });
      pos += 46 + nameLen + extraLen + commentLen;
    }

    return entries;
  }

  async function extractZipEntry(arrayBuffer, entry) {
    const dv = new DataView(arrayBuffer);
    const off = entry.localHeaderOffset;
    if (dv.getUint32(off, true) !== 0x04034b50) {
      throw new Error('Corrupt ZIP local file header.');
    }
    const nameLen = dv.getUint16(off + 26, true);
    const extraLen = dv.getUint16(off + 28, true);
    const dataStart = off + 30 + nameLen + extraLen;
    const rawSlice = new Uint8Array(arrayBuffer, dataStart, entry.compressedSize);

    let outBytes;
    if (entry.method === 0) {
      outBytes = rawSlice.slice();
    } else if (entry.method === 8) {
      outBytes = await inflateRaw(rawSlice);
    } else {
      throw new Error(`Unsupported ZIP compression method (${entry.method}).`);
    }

    return new Blob([outBytes], { type: 'application/octet-stream' });
  }

  // ------------------------------------------------------------------------
  // Image Binary Encoders: BMP (24-bit), Multi-Size ICO, Multi-Page PDF 1.4
  // ------------------------------------------------------------------------
  function encodeBMP(imageData) {
    const { width, height, data } = imageData;
    const rowStride = (width * 3 + 3) & ~3;
    const pixelDataSize = rowStride * height;
    const fileSize = 54 + pixelDataSize;
    const buf = new ArrayBuffer(fileSize);
    const dv = new DataView(buf);
    const u8 = new Uint8Array(buf);

    // BITMAPFILEHEADER
    u8[0] = 0x42; // 'B'
    u8[1] = 0x4d; // 'M'
    dv.setUint32(2, fileSize, true);
    dv.setUint32(10, 54, true);

    // BITMAPINFOHEADER
    dv.setUint32(14, 40, true);
    dv.setInt32(18, width, true);
    dv.setInt32(22, height, true);
    dv.setUint16(26, 1, true);
    dv.setUint16(28, 24, true);
    dv.setUint32(30, 0, true);
    dv.setUint32(34, pixelDataSize, true);
    dv.setInt32(38, 2835, true);
    dv.setInt32(42, 2835, true);

    // Bottom-up BGR rows (blend alpha over white)
    let dst = 54;
    for (let y = height - 1; y >= 0; y--) {
      const rowOffset = y * width * 4;
      for (let x = 0; x < width; x++) {
        const idx = rowOffset + x * 4;
        const a = data[idx + 3] / 255;
        const r = Math.round(data[idx] * a + 255 * (1 - a));
        const g = Math.round(data[idx + 1] * a + 255 * (1 - a));
        const b = Math.round(data[idx + 2] * a + 255 * (1 - a));
        u8[dst++] = b;
        u8[dst++] = g;
        u8[dst++] = r;
      }
      const pad = rowStride - width * 3;
      for (let p = 0; p < pad; p++) u8[dst++] = 0;
    }

    return new Blob([buf], { type: 'image/bmp' });
  }

  async function encodeICO(sourceCanvas) {
    const sizes = [16, 32, 48, 128];
    const pngFrames = [];

    for (const size of sizes) {
      const c = document.createElement('canvas');
      c.width = size;
      c.height = size;
      const ctx = c.getContext('2d');
      ctx.imageSmoothingEnabled = true;
      ctx.imageSmoothingQuality = 'high';
      const scale = Math.min(size / sourceCanvas.width, size / sourceCanvas.height);
      const dw = sourceCanvas.width * scale;
      const dh = sourceCanvas.height * scale;
      ctx.drawImage(sourceCanvas, (size - dw) / 2, (size - dh) / 2, dw, dh);
      const blob = await new Promise((res) => c.toBlob(res, 'image/png'));
      const bytes = new Uint8Array(await blob.arrayBuffer());
      pngFrames.push({ size, bytes });
    }

    const headerSize = 6 + pngFrames.length * 16;
    const totalSize = headerSize + pngFrames.reduce((s, f) => s + f.bytes.length, 0);
    const out = new Uint8Array(totalSize);
    const dv = new DataView(out.buffer);

    dv.setUint16(0, 0, true);
    dv.setUint16(2, 1, true); // Icon type
    dv.setUint16(4, pngFrames.length, true);

    let dataOffset = headerSize;
    pngFrames.forEach((frame, i) => {
      const entryOff = 6 + i * 16;
      out[entryOff] = frame.size >= 256 ? 0 : frame.size;
      out[entryOff + 1] = frame.size >= 256 ? 0 : frame.size;
      out[entryOff + 2] = 0;
      out[entryOff + 3] = 0;
      dv.setUint16(entryOff + 4, 1, true);
      dv.setUint16(entryOff + 6, 32, true);
      dv.setUint32(entryOff + 8, frame.bytes.length, true);
      dv.setUint32(entryOff + 12, dataOffset, true);
      out.set(frame.bytes, dataOffset);
      dataOffset += frame.bytes.length;
    });

    return new Blob([out], { type: 'image/x-icon' });
  }

  function encodeImagesToPDF(jpegItems) {
    // Valid PDF 1.4 binary writer embedding one JPEG XObject per page
    const chunks = [];
    const offsets = [0]; // object 0 is free
    let bytePos = 0;

    const pushBytes = (u8) => {
      chunks.push(u8);
      bytePos += u8.length;
    };
    const pushStr = (s) => pushBytes(textEncoder.encode(s));

    pushStr('%PDF-1.4\n%\xE2\xE3\xCF\xD3\n');

    const pageCount = jpegItems.length;
    // Object IDs:
    // 1 = Catalog
    // 2 = Pages
    // For page i (0..n-1):
    //   pageId    = 3 + i * 3
    //   contentId = 4 + i * 3
    //   imageId   = 5 + i * 3
    const kidsRefs = [];
    for (let i = 0; i < pageCount; i++) {
      kidsRefs.push(`${3 + i * 3} 0 R`);
    }

    // Obj 1: Catalog
    offsets.push(bytePos);
    pushStr('1 0 obj\n<< /Type /Catalog /Pages 2 0 R >>\nendobj\n');

    // Obj 2: Pages
    offsets.push(bytePos);
    pushStr(`2 0 obj\n<< /Type /Pages /Kids [${kidsRefs.join(' ')}] /Count ${pageCount} >>\nendobj\n`);

    jpegItems.forEach((item, i) => {
      const pageId = 3 + i * 3;
      const contentId = 4 + i * 3;
      const imageId = 5 + i * 3;

      // Convert pixel dimensions to PDF points (72 dpi, fit comfortably up to 842pt)
      const maxDim = 842;
      const scale = Math.min(1, maxDim / Math.max(item.width, item.height));
      const pw = Math.max(1, Math.round(item.width * scale * 100) / 100);
      const ph = Math.max(1, Math.round(item.height * scale * 100) / 100);

      // Page object
      offsets.push(bytePos);
      pushStr(
        `${pageId} 0 obj\n` +
        `<< /Type /Page /Parent 2 0 R /MediaBox [0 0 ${pw} ${ph}] ` +
        `/Resources << /XObject << /Im0 ${imageId} 0 R >> >> /Contents ${contentId} 0 R >>\n` +
        `endobj\n`
      );

      // Content stream
      const streamCmd = `q\n${pw} 0 0 ${ph} 0 0 cm\n/Im0 Do\nQ\n`;
      offsets.push(bytePos);
      pushStr(
        `${contentId} 0 obj\n<< /Length ${streamCmd.length} >>\nstream\n${streamCmd}endstream\nendobj\n`
      );

      // Image XObject (DCTDecode)
      offsets.push(bytePos);
      pushStr(
        `${imageId} 0 obj\n` +
        `<< /Type /XObject /Subtype /Image /Width ${item.width} /Height ${item.height} ` +
        `/ColorSpace /DeviceRGB /BitsPerComponent 8 /Filter /DCTDecode /Length ${item.bytes.length} >>\n` +
        `stream\n`
      );
      pushBytes(item.bytes);
      pushStr('\nendstream\nendobj\n');
    });

    const xrefStart = bytePos;
    pushStr(`xref\n0 ${offsets.length}\n`);
    pushStr('0000000000 65535 f \n');
    for (let i = 1; i < offsets.length; i++) {
      pushStr(`${String(offsets[i]).padStart(10, '0')} 00000 n \n`);
    }
    pushStr(
      `trailer\n<< /Size ${offsets.length} /Root 1 0 R >>\nstartxref\n${xrefStart}\n%%EOF\n`
    );

    return new Blob(chunks, { type: 'application/pdf' });
  }

  // ------------------------------------------------------------------------
  // Audio Processing & Encoders (WAV 16/24/32-float, AIFF, WebM/Opus)
  // ------------------------------------------------------------------------
  async function processAudioBuffer(srcBuffer, opts = {}) {
    const srcRate = srcBuffer.sampleRate;
    const totalDur = srcBuffer.duration;
    const trimStart = Math.max(0, Math.min(Number(opts.trimStart) || 0, totalDur - 0.05));
    const trimEnd =
      opts.trimEnd && Number(opts.trimEnd) > trimStart
        ? Math.min(Number(opts.trimEnd), totalDur)
        : totalDur;
    const outDur = Math.max(0.05, trimEnd - trimStart);

    const targetRate = Number(opts.sampleRate) || srcRate;
    const targetChannels =
      opts.channels === 'mono'
        ? 1
        : opts.channels === 'stereo'
          ? 2
          : srcBuffer.numberOfChannels;

    const frameCount = Math.max(1, Math.ceil(outDur * targetRate));
    const offline = new OfflineAudioContext(targetChannels, frameCount, targetRate);
    const source = offline.createBufferSource();
    source.buffer = srcBuffer;
    source.connect(offline.destination);
    source.start(0, trimStart, outDur);

    const rendered = await offline.startRendering();

    // Optional Peak Normalization (-1 dB or -3 dB)
    const normDb = opts.normalizeDb;
    if (normDb !== null && normDb !== undefined && normDb !== 'off') {
      const targetPeak = Math.pow(10, Number(normDb) / 20);
      let maxSample = 0;
      for (let ch = 0; ch < rendered.numberOfChannels; ch++) {
        const data = rendered.getChannelData(ch);
        for (let i = 0; i < data.length; i++) {
          const abs = Math.abs(data[i]);
          if (abs > maxSample) maxSample = abs;
        }
      }
      if (maxSample > 1e-6) {
        const gain = targetPeak / maxSample;
        for (let ch = 0; ch < rendered.numberOfChannels; ch++) {
          const data = rendered.getChannelData(ch);
          for (let i = 0; i < data.length; i++) {
            data[i] = Math.max(-1, Math.min(1, data[i] * gain));
          }
        }
      }
    }

    // Optional Fade In / Fade Out
    const fadeInSamples = Math.min(rendered.length, Math.floor((Number(opts.fadeIn) || 0) * targetRate));
    const fadeOutSamples = Math.min(rendered.length, Math.floor((Number(opts.fadeOut) || 0) * targetRate));
    if (fadeInSamples > 0 || fadeOutSamples > 0) {
      for (let ch = 0; ch < rendered.numberOfChannels; ch++) {
        const data = rendered.getChannelData(ch);
        for (let i = 0; i < fadeInSamples; i++) {
          data[i] *= i / fadeInSamples;
        }
        for (let i = 0; i < fadeOutSamples; i++) {
          const idx = data.length - 1 - i;
          data[idx] *= i / fadeOutSamples;
        }
      }
    }

    return rendered;
  }

  function encodeWAV(audioBuffer, bitDepth = 16) {
    const numChannels = audioBuffer.numberOfChannels;
    const sampleRate = audioBuffer.sampleRate;
    const length = audioBuffer.length;
    const isFloat = bitDepth === 32;
    const bytesPerSample = bitDepth / 8;
    const blockAlign = numChannels * bytesPerSample;
    const dataSize = length * blockAlign;
    const buffer = new ArrayBuffer(44 + dataSize);
    const dv = new DataView(buffer);

    const writeStr = (off, str) => {
      for (let i = 0; i < str.length; i++) dv.setUint8(off + i, str.charCodeAt(i));
    };

    writeStr(0, 'RIFF');
    dv.setUint32(4, 36 + dataSize, true);
    writeStr(8, 'WAVE');
    writeStr(12, 'fmt ');
    dv.setUint32(16, 16, true);
    dv.setUint16(20, isFloat ? 3 : 1, true); // 3 = IEEE float, 1 = PCM
    dv.setUint16(22, numChannels, true);
    dv.setUint32(24, sampleRate, true);
    dv.setUint32(28, sampleRate * blockAlign, true);
    dv.setUint16(32, blockAlign, true);
    dv.setUint16(34, bitDepth, true);
    writeStr(36, 'data');
    dv.setUint32(40, dataSize, true);

    const channels = [];
    for (let ch = 0; ch < numChannels; ch++) channels.push(audioBuffer.getChannelData(ch));

    let offset = 44;
    for (let i = 0; i < length; i++) {
      for (let ch = 0; ch < numChannels; ch++) {
        const s = Math.max(-1, Math.min(1, channels[ch][i]));
        if (bitDepth === 16) {
          dv.setInt16(offset, s < 0 ? s * 0x8000 : s * 0x7fff, true);
          offset += 2;
        } else if (bitDepth === 24) {
          const val = Math.round(s < 0 ? s * 0x800000 : s * 0x7fffff);
          dv.setUint8(offset, val & 0xff);
          dv.setUint8(offset + 1, (val >> 8) & 0xff);
          dv.setUint8(offset + 2, (val >> 16) & 0xff);
          offset += 3;
        } else {
          dv.setFloat32(offset, s, true);
          offset += 4;
        }
      }
    }

    return new Blob([buffer], { type: 'audio/wav' });
  }

  function writeFloat80BE(dv, offset, value) {
    // IEEE 754 80-bit extended precision big-endian (for AIFF sample rate)
    let sign = 0;
    if (value < 0) {
      sign = 0x8000;
      value = -value;
    }
    if (value === 0) {
      for (let i = 0; i < 10; i++) dv.setUint8(offset + i, 0);
      return;
    }
    let exp = Math.floor(Math.log2(value));
    let mant = value / Math.pow(2, exp); // 1 <= mant < 2
    const biasExp = (exp + 16383) | sign;
    const hiMant = Math.floor(mant * 0x80000000);
    const loMant = Math.floor((mant * 0x80000000 - hiMant) * 0x100000000);
    dv.setUint16(offset, biasExp, false);
    dv.setUint32(offset + 2, hiMant >>> 0, false);
    dv.setUint32(offset + 6, loMant >>> 0, false);
  }

  function encodeAIFF(audioBuffer, bitDepth = 16) {
    const numChannels = audioBuffer.numberOfChannels;
    const sampleRate = audioBuffer.sampleRate;
    const numFrames = audioBuffer.length;
    const bytesPerSample = bitDepth / 8;
    const soundDataSize = numFrames * numChannels * bytesPerSample;
    const padByte = soundDataSize % 2;
    const totalSize = 54 + soundDataSize + padByte;
    const buf = new ArrayBuffer(totalSize);
    const dv = new DataView(buf);

    const writeStr = (off, str) => {
      for (let i = 0; i < str.length; i++) dv.setUint8(off + i, str.charCodeAt(i));
    };

    writeStr(0, 'FORM');
    dv.setUint32(4, totalSize - 8, false);
    writeStr(8, 'AIFF');

    // COMM chunk (18 bytes)
    writeStr(12, 'COMM');
    dv.setUint32(16, 18, false);
    dv.setUint16(20, numChannels, false);
    dv.setUint32(22, numFrames, false);
    dv.setUint16(26, bitDepth, false);
    writeFloat80BE(dv, 28, sampleRate);

    // SSND chunk
    writeStr(38, 'SSND');
    dv.setUint32(42, 8 + soundDataSize, false);
    dv.setUint32(46, 0, false);
    dv.setUint32(50, 0, false);

    const channels = [];
    for (let ch = 0; ch < numChannels; ch++) channels.push(audioBuffer.getChannelData(ch));

    let off = 54;
    for (let i = 0; i < numFrames; i++) {
      for (let ch = 0; ch < numChannels; ch++) {
        const s = Math.max(-1, Math.min(1, channels[ch][i]));
        if (bitDepth === 16) {
          dv.setInt16(off, s < 0 ? s * 0x8000 : s * 0x7fff, false);
          off += 2;
        } else {
          const val = Math.round(s < 0 ? s * 0x800000 : s * 0x7fffff);
          dv.setUint8(off, (val >> 16) & 0xff);
          dv.setUint8(off + 1, (val >> 8) & 0xff);
          dv.setUint8(off + 2, val & 0xff);
          off += 3;
        }
      }
    }

    return new Blob([buf], { type: 'audio/aiff' });
  }

  async function encodeAudioWebM(audioBuffer, onProgress) {
    if (typeof MediaRecorder === 'undefined') {
      throw new Error('MediaRecorder is unavailable in this browser.');
    }
    const mime = MediaRecorder.isTypeSupported('audio/webm;codecs=opus')
      ? 'audio/webm;codecs=opus'
      : 'audio/webm';

    const ctx = new (window.AudioContext || window.webkitAudioContext)({
      sampleRate: audioBuffer.sampleRate,
    });
    const dest = ctx.createMediaStreamDestination();
    const src = ctx.createBufferSource();
    src.buffer = audioBuffer;
    src.connect(dest);

    const chunks = [];
    const recorder = new MediaRecorder(dest.stream, {
      mimeType: mime,
      audioBitsPerSecond: 192000,
    });
    recorder.ondataavailable = (e) => {
      if (e.data && e.data.size > 0) chunks.push(e.data);
    };

    const donePromise = new Promise((resolve) => {
      recorder.onstop = () => resolve(new Blob(chunks, { type: mime }));
    });

    const startTime = performance.now();
    const durMs = audioBuffer.duration * 1000;
    const timer = setInterval(() => {
      if (onProgress) {
        const pct = Math.min(96, Math.round(((performance.now() - startTime) / durMs) * 100));
        onProgress(pct);
      }
    }, 120);

    recorder.start();
    src.start();
    src.onended = () => {
      clearInterval(timer);
      if (recorder.state !== 'inactive') recorder.stop();
      ctx.close().catch(() => {});
    };

    return donePromise;
  }

  // ------------------------------------------------------------------------
  // Pure-JS Animated GIF89a Encoder (256-color Global Palette + LZW)
  // ------------------------------------------------------------------------
  function buildGifPalette() {
    // 6x6x6 RGB cube (216 colors) + 40 smooth grayscale levels = 256 entries
    const palette = new Uint8Array(256 * 3);
    let idx = 0;
    const levels = [0, 51, 102, 153, 204, 255];
    for (let r = 0; r < 6; r++) {
      for (let g = 0; g < 6; g++) {
        for (let b = 0; b < 6; b++) {
          palette[idx++] = levels[r];
          palette[idx++] = levels[g];
          palette[idx++] = levels[b];
        }
      }
    }
    for (let i = 0; i < 40; i++) {
      const v = Math.round((i / 39) * 255);
      palette[idx++] = v;
      palette[idx++] = v;
      palette[idx++] = v;
    }
    return palette;
  }

  const BAYER2 = [
    [-12, 12],
    [4, -4],
  ];

  function quantizeFrame(imageData) {
    const { width, height, data } = imageData;
    const indices = new Uint8Array(width * height);
    for (let y = 0; y < height; y++) {
      const bRow = BAYER2[y & 1];
      for (let x = 0; x < width; x++) {
        const p = (y * width + x) * 4;
        const d = bRow[x & 1];
        const r = Math.max(0, Math.min(255, data[p] + d));
        const g = Math.max(0, Math.min(255, data[p + 1] + d));
        const b = Math.max(0, Math.min(255, data[p + 2] + d));
        if (Math.abs(r - g) < 10 && Math.abs(g - b) < 10) {
          const lum = Math.round((r + g + b) / 3);
          indices[y * width + x] = 216 + Math.min(39, Math.round((lum / 255) * 39));
        } else {
          const ri = Math.round(r / 51);
          const gi = Math.round(g / 51);
          const bi = Math.round(b / 51);
          indices[y * width + x] = ri * 36 + gi * 6 + bi;
        }
      }
    }
    return indices;
  }

  function lzwEncodeGif(indices) {
    const minCodeSize = 8;
    const clearCode = 256;
    const eoiCode = 257;
    const out = [minCodeSize];

    let bitBuf = 0;
    let bitCount = 0;
    let block = [];

    const flushBlock = () => {
      if (block.length > 0) {
        out.push(block.length, ...block);
        block = [];
      }
    };

    const writeCode = (code, size) => {
      bitBuf |= code << bitCount;
      bitCount += size;
      while (bitCount >= 8) {
        block.push(bitBuf & 0xff);
        bitBuf >>>= 8;
        bitCount -= 8;
        if (block.length === 255) flushBlock();
      }
    };

    let codeSize = 9;
    let nextCode = 258;
    let dict = new Map();

    writeCode(clearCode, codeSize);
    let prefix = indices[0];

    for (let i = 1; i < indices.length; i++) {
      const k = indices[i];
      const key = (prefix << 8) | k;
      const found = dict.get(key);
      if (found !== undefined) {
        prefix = found;
      } else {
        writeCode(prefix, codeSize);
        if (nextCode < 4096) {
          dict.set(key, nextCode++);
          if (nextCode > (1 << codeSize) && codeSize < 12) {
            codeSize++;
          }
        } else {
          writeCode(clearCode, codeSize);
          dict = new Map();
          codeSize = 9;
          nextCode = 258;
        }
        prefix = k;
      }
    }

    writeCode(prefix, codeSize);
    writeCode(eoiCode, codeSize);
    if (bitCount > 0) {
      block.push(bitBuf & 0xff);
    }
    flushBlock();
    out.push(0); // block terminator
    return new Uint8Array(out);
  }

  function encodeGIF(framesImageData, width, height, delayCs = 10) {
    const parts = [];
    const palette = buildGifPalette();

    // Header + Logical Screen Descriptor
    const header = new Uint8Array(13);
    header.set([0x47, 0x49, 0x46, 0x38, 0x39, 0x61], 0); // GIF89a
    const hdv = new DataView(header.buffer);
    hdv.setUint16(6, width, true);
    hdv.setUint16(8, height, true);
    header[10] = 0xf7; // Global Color Table flag + 8-bit color res + 256 colors
    header[11] = 0;
    header[12] = 0;
    parts.push(header, palette);

    // NETSCAPE2.0 infinite loop extension
    parts.push(
      new Uint8Array([
        0x21, 0xff, 0x0b,
        0x4e, 0x45, 0x54, 0x53, 0x43, 0x41, 0x50, 0x45, 0x32, 0x2e, 0x30,
        0x03, 0x01, 0x00, 0x00, 0x00,
      ])
    );

    for (const imgData of framesImageData) {
      // Graphic Control Extension
      const gce = new Uint8Array(8);
      gce[0] = 0x21;
      gce[1] = 0xf9;
      gce[2] = 0x04;
      gce[3] = 0x04; // dispose none
      gce[4] = delayCs & 0xff;
      gce[5] = (delayCs >> 8) & 0xff;
      gce[6] = 0;
      gce[7] = 0;

      // Image Descriptor
      const desc = new Uint8Array(10);
      desc[0] = 0x2c;
      const ddv = new DataView(desc.buffer);
      ddv.setUint16(1, 0, true);
      ddv.setUint16(3, 0, true);
      ddv.setUint16(5, width, true);
      ddv.setUint16(7, height, true);
      desc[9] = 0;

      const quantized = quantizeFrame(imgData);
      const lzwBytes = lzwEncodeGif(quantized);
      parts.push(gce, desc, lzwBytes);
    }

    parts.push(new Uint8Array([0x3b])); // Trailer
    return new Blob(parts, { type: 'image/gif' });
  }

  // ------------------------------------------------------------------------
  // Structured Data Converter (JSON, CSV, TSV, YAML, XML, HTML Table)
  // ------------------------------------------------------------------------
  function detectDataFormat(filename, text = '') {
    const ext = (filename.split('.').pop() || '').toLowerCase();
    if (ext === 'json') return 'json';
    if (ext === 'csv') return 'csv';
    if (ext === 'tsv') return 'tsv';
    if (ext === 'yaml' || ext === 'yml') return 'yaml';
    if (ext === 'xml') return 'xml';
    const trimmed = text.trim();
    if (trimmed.startsWith('{') || trimmed.startsWith('[')) return 'json';
    if (trimmed.startsWith('<')) return 'xml';
    if (trimmed.includes('\t')) return 'tsv';
    return 'csv';
  }

  function parseDelimited(text, delimiter = ',') {
    const rows = [];
    let row = [];
    let field = '';
    let inQuotes = false;

    for (let i = 0; i < text.length; i++) {
      const ch = text[i];
      if (inQuotes) {
        if (ch === '"') {
          if (text[i + 1] === '"') {
            field += '"';
            i++;
          } else {
            inQuotes = false;
          }
        } else {
          field += ch;
        }
      } else if (ch === '"') {
        inQuotes = true;
      } else if (ch === delimiter) {
        row.push(field);
        field = '';
      } else if (ch === '\r' || ch === '\n') {
        if (ch === '\r' && text[i + 1] === '\n') i++;
        row.push(field);
        if (row.some((cell) => cell.trim() !== '')) rows.push(row);
        row = [];
        field = '';
      } else {
        field += ch;
      }
    }
    row.push(field);
    if (row.some((cell) => cell.trim() !== '')) rows.push(row);

    if (rows.length === 0) return [];
    const headers = rows[0].map((h, i) => h.trim() || `column_${i + 1}`);
    return rows.slice(1).map((r) => {
      const obj = {};
      headers.forEach((h, idx) => {
        const raw = r[idx] !== undefined ? r[idx].trim() : '';
        if (raw === 'true') obj[h] = true;
        else if (raw === 'false') obj[h] = false;
        else if (raw !== '' && !Number.isNaN(Number(raw)) && /^[-+]?\d+(\.\d+)?$/.test(raw)) {
          obj[h] = Number(raw);
        } else {
          obj[h] = raw;
        }
      });
      return obj;
    });
  }

  function parseYamlScalar(raw) {
    const val = raw.trim();
    if (val === '' || val === 'null' || val === '~') return null;
    if (val === 'true') return true;
    if (val === 'false') return false;
    if ((val.startsWith('"') && val.endsWith('"')) || (val.startsWith("'") && val.endsWith("'"))) {
      return val.slice(1, -1);
    }
    if (/^[-+]?\d+(\.\d+)?$/.test(val)) return Number(val);
    return val;
  }

  function parseSimpleYAML(text) {
    const lines = text.split(/\r?\n/).filter((l) => l.trim() !== '' && !l.trim().startsWith('#'));
    if (lines.length === 0) return {};

    // Support top-level array of objects or key-value maps
    if (lines[0].trim().startsWith('- ')) {
      const arr = [];
      let current = null;
      for (const line of lines) {
        const trimmed = line.trim();
        if (trimmed.startsWith('- ')) {
          const rest = trimmed.slice(2).trim();
          const colon = rest.indexOf(':');
          if (colon > 0) {
            current = {};
            const k = rest.slice(0, colon).trim();
            const v = rest.slice(colon + 1).trim();
            current[k] = parseYamlScalar(v);
            arr.push(current);
          } else {
            current = null;
            arr.push(parseYamlScalar(rest));
          }
        } else if (current && trimmed.includes(':')) {
          const colon = trimmed.indexOf(':');
          const k = trimmed.slice(0, colon).trim();
          const v = trimmed.slice(colon + 1).trim();
          current[k] = parseYamlScalar(v);
        }
      }
      return arr;
    }

    const root = {};
    let currentSection = null;
    for (const line of lines) {
      const indent = line.search(/\S/);
      const trimmed = line.trim();
      const colon = trimmed.indexOf(':');
      if (colon < 0) continue;
      const key = trimmed.slice(0, colon).trim();
      const valStr = trimmed.slice(colon + 1).trim();
      if (indent === 0) {
        if (valStr === '') {
          root[key] = {};
          currentSection = root[key];
        } else {
          root[key] = parseYamlScalar(valStr);
          currentSection = null;
        }
      } else if (currentSection && typeof currentSection === 'object') {
        currentSection[key] = parseYamlScalar(valStr);
      }
    }
    return root;
  }

  function xmlNodeToObject(node) {
    const children = Array.from(node.children);
    if (children.length === 0) {
      return parseYamlScalar(node.textContent || '');
    }
    const obj = {};
    for (const child of children) {
      const tag = child.tagName;
      const val = xmlNodeToObject(child);
      if (obj[tag] !== undefined) {
        if (!Array.isArray(obj[tag])) obj[tag] = [obj[tag]];
        obj[tag].push(val);
      } else {
        obj[tag] = val;
      }
    }
    return obj;
  }

  function parseData(text, format) {
    if (format === 'json') return JSON.parse(text);
    if (format === 'csv') return parseDelimited(text, ',');
    if (format === 'tsv') return parseDelimited(text, '\t');
    if (format === 'yaml') return parseSimpleYAML(text);
    if (format === 'xml') {
      const doc = new DOMParser().parseFromString(text, 'application/xml');
      const err = doc.querySelector('parsererror');
      if (err) throw new Error('Invalid XML syntax.');
      const parsed = xmlNodeToObject(doc.documentElement);
      const keys = Object.keys(parsed);
      if (keys.length === 1 && Array.isArray(parsed[keys[0]])) {
        return parsed[keys[0]];
      }
      return parsed;
    }
    return { raw: text };
  }

  function toRowsArray(data) {
    if (Array.isArray(data)) {
      return data.map((item) =>
        item && typeof item === 'object' && !Array.isArray(item) ? item : { value: item }
      );
    }
    if (data && typeof data === 'object') return [data];
    return [{ value: data }];
  }

  function serializeDelimited(data, delimiter = ',') {
    const rows = toRowsArray(data);
    if (rows.length === 0) return '';
    const headerSet = new Set();
    rows.forEach((r) => Object.keys(r).forEach((k) => headerSet.add(k)));
    const headers = Array.from(headerSet);

    const escapeCell = (val) => {
      const str = val === null || val === undefined ? '' : typeof val === 'object' ? JSON.stringify(val) : String(val);
      if (str.includes(delimiter) || str.includes('"') || str.includes('\n') || str.includes('\r')) {
        return `"${str.replace(/"/g, '""')}"`;
      }
      return str;
    };

    const lines = [headers.map(escapeCell).join(delimiter)];
    for (const r of rows) {
      lines.push(headers.map((h) => escapeCell(r[h])).join(delimiter));
    }
    return lines.join('\n');
  }

  function yamlScalar(v) {
    if (v === null || v === undefined) return 'null';
    if (typeof v === 'number' || typeof v === 'boolean') return String(v);
    const s = String(v);
    if (s === '' || /[:#\n\r\t]|^\s|\s$/.test(s) || /^(true|false|null|yes|no)$/i.test(s)) {
      return JSON.stringify(s);
    }
    return s;
  }

  function serializeYAML(data, indent = 0) {
    const pad = '  '.repeat(indent);
    if (Array.isArray(data)) {
      if (data.length === 0) return `${pad}[]`;
      return data
        .map((item) => {
          if (item && typeof item === 'object' && !Array.isArray(item)) {
            const entries = Object.entries(item);
            if (entries.length === 0) return `${pad}- {}`;
            const [firstK, firstV] = entries[0];
            const firstLine = `${pad}- ${firstK}: ${typeof firstV === 'object' && firstV !== null ? '\n' + serializeYAML(firstV, indent + 2) : yamlScalar(firstV)}`;
            const rest = entries.slice(1).map(([k, v]) => {
              if (typeof v === 'object' && v !== null) {
                return `${pad}  ${k}:\n${serializeYAML(v, indent + 2)}`;
              }
              return `${pad}  ${k}: ${yamlScalar(v)}`;
            });
            return [firstLine, ...rest].join('\n');
          }
          return `${pad}- ${yamlScalar(item)}`;
        })
        .join('\n');
    }
    if (data && typeof data === 'object') {
      return Object.entries(data)
        .map(([k, v]) => {
          if (typeof v === 'object' && v !== null) {
            return `${pad}${k}:\n${serializeYAML(v, indent + 1)}`;
          }
          return `${pad}${k}: ${yamlScalar(v)}`;
        })
        .join('\n');
    }
    return `${pad}${yamlScalar(data)}`;
  }

  function escapeXml(str) {
    return String(str)
      .replace(/&/g, '&amp;')
      .replace(/</g, '&lt;')
      .replace(/>/g, '&gt;')
      .replace(/"/g, '&quot;');
  }

  function safeXmlTag(name) {
    const cleaned = String(name).replace(/[^a-zA-Z0-9_.-]/g, '_');
    return /^[a-zA-Z_]/.test(cleaned) ? cleaned : `field_${cleaned}`;
  }

  function serializeXML(data, rootName = 'dataset') {
    const buildNode = (tag, val, level) => {
      const pad = '  '.repeat(level);
      const t = safeXmlTag(tag);
      if (val === null || val === undefined) return `${pad}<${t}/>`;
      if (Array.isArray(val)) {
        return val.map((item) => buildNode(t, item, level)).join('\n');
      }
      if (typeof val === 'object') {
        const inner = Object.entries(val)
          .map(([k, v]) => buildNode(k, v, level + 1))
          .join('\n');
        return `${pad}<${t}>\n${inner}\n${pad}</${t}>`;
      }
      return `${pad}<${t}>${escapeXml(val)}</${t}>`;
    };

    const body = Array.isArray(data)
      ? data.map((row) => buildNode('record', row, 1)).join('\n')
      : Object.entries(data || {})
          .map(([k, v]) => buildNode(k, v, 1))
          .join('\n');
    return `<?xml version="1.0" encoding="UTF-8"?>\n<${rootName}>\n${body}\n</${rootName}>\n`;
  }

  function serializeHTMLTable(data) {
    const rows = toRowsArray(data);
    if (rows.length === 0) return '<table></table>';
    const headers = Array.from(new Set(rows.flatMap((r) => Object.keys(r))));
    const th = headers.map((h) => `      <th>${escapeXml(h)}</th>`).join('\n');
    const tr = rows
      .map(
        (r) =>
          `    <tr>\n` +
          headers.map((h) => `      <td>${escapeXml(r[h] ?? '')}</td>`).join('\n') +
          `\n    </tr>`
      )
      .join('\n');
    return `<!DOCTYPE html>\n<html lang="en">\n<head>\n  <meta charset="utf-8">\n  <title>Exported Dataset</title>\n  <style>body{font-family:system-ui,sans-serif;margin:24px}table{border-collapse:collapse;width:100%}th,td{border:1px solid #d0d7de;padding:8px 12px;text-align:left}th{background:#f0f4f9}</style>\n</head>\n<body>\n  <table>\n    <thead>\n    <tr>\n${th}\n    </tr>\n    </thead>\n    <tbody>\n${tr}\n    </tbody>\n  </table>\n</body>\n</html>\n`;
  }

  function serializeData(data, targetFormat, opts = {}) {
    const pretty = opts.pretty !== false;
    switch (targetFormat) {
      case 'json':
        return JSON.stringify(data, null, pretty ? 2 : 0);
      case 'csv':
        return serializeDelimited(data, ',');
      case 'tsv':
        return serializeDelimited(data, '\t');
      case 'yaml':
        return serializeYAML(data) + '\n';
      case 'xml':
        return serializeXML(data);
      case 'html':
        return serializeHTMLTable(data);
      default:
        return JSON.stringify(data, null, 2);
    }
  }

  // ------------------------------------------------------------------------
  // Chunk Splitter (Deterministic Multi-Part Packager + SHA-256 Manifest)
  // ------------------------------------------------------------------------
  async function splitFileToChunkZip(file, chunkSizeBytes, onProgress) {
    const totalSize = file.size;
    const partCount = Math.max(1, Math.ceil(totalSize / chunkSizeBytes));
    const entries = [];
    const partsManifest = [];

    const sourceHash = await computeHashes(file);

    for (let i = 0; i < partCount; i++) {
      const start = i * chunkSizeBytes;
      const end = Math.min(totalSize, start + chunkSizeBytes);
      const slice = file.slice(start, end);
      const ab = await slice.arrayBuffer();
      const u8 = new Uint8Array(ab);
      const partName = `${file.name}.part${String(i + 1).padStart(3, '0')}`;
      const partSha = await sha256Hex(ab);
      partsManifest.push({
        index: i + 1,
        file: partName,
        offset: start,
        size: u8.length,
        sha256: partSha,
        crc32: toHex32(crc32(u8)),
      });
      entries.push({ name: partName, data: u8 });
      if (onProgress) onProgress(Math.round(((i + 1) / partCount) * 85));
    }

    const manifest = {
      schema: 'akami.chunk.v1',
      createdAt: new Date().toISOString(),
      source: {
        name: file.name,
        size: totalSize,
        type: file.type || 'application/octet-stream',
        sha256: sourceHash.sha256,
        crc32: sourceHash.crc32,
      },
      chunkSize: chunkSizeBytes,
      totalParts: partCount,
      parts: partsManifest,
    };

    entries.unshift({
      name: `${file.name}.manifest.json`,
      data: textEncoder.encode(JSON.stringify(manifest, null, 2)),
    });

    const zipBlob = await createZip(entries, { compress: false });
    if (onProgress) onProgress(100);
    return zipBlob;
  }

  // ------------------------------------------------------------------------
  // Procedural Sample Media Generator (Instant Offline Testing)
  // ------------------------------------------------------------------------
  async function generateSampleImage() {
    const w = 1600;
    const h = 1000;
    const c = document.createElement('canvas');
    c.width = w;
    c.height = h;
    const ctx = c.getContext('2d');

    // Atmospheric alpine twilight sky
    const sky = ctx.createLinearGradient(0, 0, 0, h * 0.72);
    sky.addColorStop(0, '#0f2547');
    sky.addColorStop(0.45, '#2b5998');
    sky.addColorStop(0.82, '#d88b6e');
    sky.addColorStop(1, '#f7d6a8');
    ctx.fillStyle = sky;
    ctx.fillRect(0, 0, w, h);

    // Sun glow
    const sun = ctx.createRadialGradient(w * 0.68, h * 0.42, 10, w * 0.68, h * 0.42, 340);
    sun.addColorStop(0, 'rgba(255, 248, 224, 0.95)');
    sun.addColorStop(0.3, 'rgba(255, 206, 146, 0.45)');
    sun.addColorStop(1, 'rgba(255, 206, 146, 0)');
    ctx.fillStyle = sun;
    ctx.fillRect(0, 0, w, h);

    // Layered mountain ridges with fine detail
    const drawRidge = (baseY, amp, freq, seed, color) => {
      ctx.beginPath();
      ctx.moveTo(0, h);
      for (let x = 0; x <= w; x += 8) {
        const y =
          baseY -
          Math.sin(x * freq + seed) * amp -
          Math.sin(x * freq * 2.3 + seed * 1.7) * (amp * 0.35) -
          Math.cos(x * freq * 5.1 + seed) * (amp * 0.12);
        ctx.lineTo(x, y);
      }
      ctx.lineTo(w, h);
      ctx.closePath();
      ctx.fillStyle = color;
      ctx.fill();
    };

    drawRidge(h * 0.62, 130, 0.0032, 0.8, '#39557a');
    drawRidge(h * 0.7, 105, 0.0044, 2.4, '#243a56');
    drawRidge(h * 0.8, 72, 0.0058, 4.1, '#162538');

    // Fine color calibration chart strip at bottom-left (useful for compression inspection)
    const swatches = ['#0B57D0', '#146C2E', '#E37400', '#B3261E', '#6750A4', '#00639B', '#F8FAFD', '#1F1F1F'];
    ctx.fillStyle = 'rgba(17, 19, 24, 0.72)';
    ctx.beginPath();
    ctx.roundRect(44, h - 118, 470, 74, 18);
    ctx.fill();

    swatches.forEach((col, i) => {
      ctx.fillStyle = col;
      ctx.beginPath();
      ctx.roundRect(62 + i * 54, h - 102, 42, 42, 9);
      ctx.fill();
    });

    ctx.fillStyle = 'rgba(255, 255, 255, 0.88)';
    ctx.font = '600 22px system-ui, sans-serif';
    ctx.fillText('AKAMI CONVERTER REFERENCE FRAME · 1600×1000 · sRGB 8-BIT', 540, h - 72);

    const blob = await new Promise((res) => c.toBlob(res, 'image/png'));
    return new File([blob], 'alpine_studio_reference.png', { type: 'image/png' });
  }

  function generateSampleAudio() {
    const sampleRate = 48000;
    const duration = 4.0;
    const length = Math.floor(sampleRate * duration);
    const offline = new OfflineAudioContext(2, length, sampleRate);
    const buf = offline.createBuffer(2, length, sampleRate);
    const left = buf.getChannelData(0);
    const right = buf.getChannelData(1);

    // Warm Cmaj9 -> Fmaj7 stereo electric piano progression
    const chords = [
      { start: 0.0, end: 2.0, freqs: [261.63, 329.63, 392.0, 493.88, 587.33] },
      { start: 2.0, end: 4.0, freqs: [174.61, 261.63, 329.63, 440.0, 523.25] },
    ];

    for (const chord of chords) {
      const s0 = Math.floor(chord.start * sampleRate);
      const s1 = Math.floor(chord.end * sampleRate);
      const dur = chord.end - chord.start;
      for (let i = s0; i < s1; i++) {
        const t = (i - s0) / sampleRate;
        const env = Math.min(1, t / 0.04) * Math.exp(-t * 1.45) * Math.min(1, (dur - t) / 0.12);
        let lSum = 0;
        let rSum = 0;
        chord.freqs.forEach((f, idx) => {
          const pan = (idx / (chord.freqs.length - 1)) * 0.6 + 0.2;
          const wave =
            Math.sin(2 * Math.PI * f * t) * 0.72 +
            Math.sin(2 * Math.PI * f * 2 * t) * 0.2 * Math.exp(-t * 2.6) +
            Math.sin(2 * Math.PI * f * 3 * t) * 0.08 * Math.exp(-t * 4.0);
          lSum += wave * (1 - pan);
          rSum += wave * pan;
        });
        left[i] += (lSum / chord.freqs.length) * env * 0.85;
        right[i] += (rSum / chord.freqs.length) * env * 0.85;
      }
    }

    const wavBlob = encodeWAV(buf, 16);
    return new File([wavBlob], 'studio_chord_48khz.wav', { type: 'audio/wav' });
  }

  function generateSampleCsv() {
    const codecs = ['webp', 'avif', 'vp9', 'opus', 'pcm_s24le', 'deflate'];
    const regions = ['eu-central-1', 'eu-west-2', 'us-east-1', 'ap-northeast-1'];
    const lines = ['job_id,region,codec,input_mb,output_mb,ratio_pct,duration_ms,status'];
    for (let i = 1; i <= 80; i++) {
      const codec = codecs[i % codecs.length];
      const region = regions[i % regions.length];
      const inputMb = (12.4 + ((i * 37) % 480) + (i % 7) * 0.35).toFixed(2);
      const factor = codec === 'pcm_s24le' ? 1.15 : 0.34 + ((i * 13) % 35) / 100;
      const outputMb = (Number(inputMb) * factor).toFixed(2);
      const ratio = (((Number(outputMb) - Number(inputMb)) / Number(inputMb)) * 100).toFixed(1);
      const dur = 420 + ((i * 97) % 6400);
      lines.push(`ak-${String(1000 + i)},${region},${codec},${inputMb},${outputMb},${ratio},${dur},completed`);
    }
    const blob = new Blob([lines.join('\n') + '\n'], { type: 'text/csv' });
    return new File([blob], 'transcode_pipeline_metrics.csv', { type: 'text/csv' });
  }

  return {
    crc32,
    toHex32,
    computeHashes,
    createZip,
    parseZip,
    extractZipEntry,
    encodeBMP,
    encodeICO,
    encodeImagesToPDF,
    processAudioBuffer,
    encodeWAV,
    encodeAIFF,
    encodeAudioWebM,
    encodeGIF,
    detectDataFormat,
    parseData,
    serializeData,
    splitFileToChunkZip,
    generateSampleImage,
    generateSampleAudio,
    generateSampleCsv,
  };
})();
