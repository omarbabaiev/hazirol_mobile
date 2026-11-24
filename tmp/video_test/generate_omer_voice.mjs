import fs from "node:fs";
import path from "node:path";
import { execSync } from "node:child_process";

const ENV_PATH = "/Users/omarbabayev/dejavu-reels/.env";
let ELEVENLABS_API_KEY = "";
if (fs.existsSync(ENV_PATH)) {
  const envContent = fs.readFileSync(ENV_PATH, "utf8");
  for (const line of envContent.split("\n")) {
    if (line.startsWith("ELEVENLABS_API_KEY=")) {
      ELEVENLABS_API_KEY = line.split("=")[1].trim().replace(/^["\x27]|["\x27]$/g, "");
    }
  }
}

if (!ELEVENLABS_API_KEY) {
  console.error("ELEVENLABS_API_KEY tapılmadı!");
  process.exit(1);
}

const VOICE_ID = "5zFXuuLFzgXwoUoGu80G"; // Ömər
const MODEL_ID = "eleven_v4";
const LANGUAGE_CODE = "az";

const SCENES = [
  {
    id: "part_01_hook",
    text: "Salam dostum! İmtahana hazırsan? Gəl bu sualı elə darmadağın edək ki, heç vaxt yadından çıxmasın!"
  },
  {
    id: "part_02_question",
    text: "Sual soruşur: Hansı qurğu məlumatı kompüterə DAXİL edir?"
  },
  {
    id: "part_03_monitor",
    text: "Gəl variantları tutaq! Birinci: Monitor. Qardaşım, monitor sənə kino göstərir, yəni məlumatı bayıra çıxarır. Xaricetmədir, getdi!"
  },
  {
    id: "part_04_printer",
    text: "İkinci: Printer. Kağızı bayıra çap edib atır, bu da xaricetmədir, getdi!"
  },
  {
    id: "part_05_dinamik",
    text: "Üçüncü: Dinamik. Mahnını oxuyub səsi çölə yayır, bu da getdi!"
  },
  {
    id: "part_06_skaner",
    text: "Bəs Skaner? Bax bu başqa məsələ! Kağızı qoyursan, vııızt edib şəkli kompüterin beyninə daxil edir!"
  },
  {
    id: "part_07_rule",
    text: "Qızıl qayda: Kənardan içəri girirsə — Daxiletmədir!"
  },
  {
    id: "part_08_outro",
    text: "Düzgün cavab: C bəndi, Skaner! Hazırol ilə sən artıq qalibsən!"
  }
];

const AUDIO_DIR = "tmp/video_test/audio_omer";
fs.mkdirSync(AUDIO_DIR, { recursive: true });

async function run() {
  console.log("ElevenLabs: Ömər səsi ilə generasiya başlayır...");
  const timing = [];
  let currentTime = 0;

  const concatList = [];

  for (let i = 0; i < SCENES.length; i++) {
    const sc = SCENES[i];
    console.log(`[${i+1}/${SCENES.length}] Səsləndirilir: ${sc.id}...`);

    const res = await fetch(`https://api.elevenlabs.io/v1/text-to-speech/${VOICE_ID}?output_format=mp3_44100_128`, {
      method: "POST",
      headers: {
        "xi-api-key": ELEVENLABS_API_KEY,
        "Content-Type": "application/json"
      },
      body: JSON.stringify({
        text: sc.text,
        model_id: MODEL_ID,
        language_code: LANGUAGE_CODE,
        voice_settings: {
          stability: 0.5,
          similarity_boost: 0.75
        }
      })
    });

    if (!res.ok) {
      console.error(`Xəta ${sc.id}:`, await res.text());
      process.exit(1);
    }

    const buffer = Buffer.from(await res.arrayBuffer());
    const mp3File = path.join(AUDIO_DIR, `${sc.id}.mp3`);
    fs.writeFileSync(mp3File, buffer);

    // Get duration via ffprobe
    const durationStr = execSync(
      `/opt/homebrew/bin/ffprobe -i "${mp3File}" -show_entries format=duration -v quiet -of csv="p=0"`
    ).toString().trim();
    const duration = parseFloat(durationStr);

    timing.push({
      id: sc.id,
      text: sc.text,
      start: currentTime,
      end: currentTime + duration,
      duration: duration,
      file: mp3File
    });

    currentTime += duration;
    concatList.push(`file '${path.resolve(mp3File)}'`);
  }

  // Write concat.txt and merge full audio
  const concatPath = path.join(AUDIO_DIR, "concat.txt");
  fs.writeFileSync(concatPath, concatList.join("\n"));

  const fullAudio = "tmp/video_test/vo_omer_full.mp3";
  execSync(`/opt/homebrew/bin/ffmpeg -y -f concat -safe 0 -i "${concatPath}" -c:a libmp3lame -q:a 2 "${fullAudio}"`);

  // Save timings json for python animator
  const timingPath = "tmp/video_test/omer_timing.json";
  fs.writeFileSync(timingPath, JSON.stringify({
    totalDuration: currentTime,
    scenes: timing
  }, null, 2));

  console.log(`Tamamlandı! Tam müddət: ${currentTime.toFixed(2)} saniyə.`);
  console.log(`Fayl: ${fullAudio}`);
}

run();
