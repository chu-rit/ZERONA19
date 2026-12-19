const http = require('node:http');
const fs = require('node:fs');
const path = require('node:path');
const assert = require('node:assert/strict');
const { spawn, execFile } = require('node:child_process');

const port = Number(process.env.WEB_PORT || 3000);
const llmPort = Number(process.env.LLM_PORT || 8085);
const llmBaseUrl = process.env.LLM_BASE_URL || `http://localhost:${llmPort}/v1`;
const endpoint = process.env.LLM_URL || `${llmBaseUrl}/chat/completions`;
const modelsEndpoint = endpoint.replace(/\/chat\/completions$/, '/models');
const model = process.env.LLM_MODEL || 'local-model';
const llmExe = process.env.LLM_EXE || 'C:\\Work\\llm\\cuda-bin\\llama-server.exe';
const llmModelPath = process.env.LLM_MODEL_PATH || 'D:\\Work\\llm\\Qwen3.5-4B-Uncensored-HauhauCS-Aggressive-Q4_K_M.gguf';

function requireArray(value, name) {
  if (!Array.isArray(value) || value.length === 0) throw new Error(`${name} 설정이 비어 있습니다.`);
}

function requireChance(value, name) {
  if (typeof value !== 'number' || value < 0 || value > 1) throw new Error(`${name} 확률은 0~1 숫자여야 합니다.`);
}

function loadConfig() {
  const file = path.join(__dirname, 'game-config.json');
  const config = JSON.parse(fs.readFileSync(file, 'utf8'));
  const visitor = config.visitor;

  requireArray(visitor.names_male, '남성 생존자 이름');
  requireArray(visitor.names_female, '여성 생존자 이름');
  // 설정 파일은 성별별 이름 목록을 쓰므로, 기존 코드가 쓰는 통합 목록으로 합쳐 둔다
  visitor.names = [...visitor.names_male, ...visitor.names_female];
  requireArray(visitor.jobs, '직업');
  requireArray(visitor.personalities, '성격');
  requireArray(visitor.secrets, '비밀');
  Object.entries(visitor.chances).forEach(([name, value]) => {
    // commonIllness처럼 증상별 확률을 담은 중첩 객체는 안쪽까지 검사한다
    if (value && typeof value === 'object') {
      Object.entries(value).forEach(([id, chance]) => {
        if (!visitor.symptoms[id]) throw new Error(`증상 설정에 없는 ${id}가 chances.${name}에 있습니다.`);
        requireChance(chance, `${name}.${id}`);
      });
    } else {
      requireChance(value, name);
    }
  });
  Object.entries(visitor.symptoms).forEach(([name, symptom]) => {
    if (!symptom.label) throw new Error(`${name} 증상 label이 없습니다.`);
  });

  requireArray(config.disease.variants, '전염병 변종');
  config.disease.variants.forEach((variant) => {
    if (!variant.name || !variant.transmission) throw new Error('전염병 이름과 전염 방식이 필요합니다.');
    requireChance(variant.symptomaticWhenInfected, `${variant.name} 증상 발현`);
    if (!Number.isInteger(variant.incubationDays.min) || !Number.isInteger(variant.incubationDays.max) || variant.incubationDays.min > variant.incubationDays.max) {
      throw new Error(`${variant.name} 잠복기 범위가 올바르지 않습니다.`);
    }
    if (!Number.isInteger(variant.testFalseNegativeDays) || variant.testFalseNegativeDays < 0) {
      throw new Error(`${variant.name} 검사 음성 기간이 올바르지 않습니다.`);
    }
    requireArray(variant.signatures, `${variant.name} 대표 증상`);
    variant.signatures.forEach((id) => {
      if (!visitor.symptoms[id]) throw new Error(`증상 설정에 없는 ${id}가 ${variant.name}에 있습니다.`);
    });
    // 설정 파일에는 대표 증상 목록만 있으므로, Godot 이지 모드와 같은
    // 발현율(1.0 / 0.8)로 symptomChances를 만들어 기존 코드가 그대로 쓰게 한다
    const signatureRates = [1.0, 0.8];
    variant.symptomChances = Object.fromEntries(
      variant.signatures.map((id, index) => [id, signatureRates[index] ?? 0.5]),
    );
  });

  return config;
}

const config = loadConfig();
const visitorConfig = config.visitor;
const diseaseConfig = config.disease;

function pick(list) {
  return list[Math.floor(Math.random() * list.length)];
}

function run(command, args) {
  return new Promise((resolve, reject) => {
    execFile(command, args, (error, stdout, stderr) => {
      if (error) reject(new Error(stderr || error.message));
      else resolve(stdout);
    });
  });
}

function sleep(ms) {
  return new Promise((resolve) => setTimeout(resolve, ms));
}

async function isLlmRunning() {
  const controller = new AbortController();
  const timeout = setTimeout(() => controller.abort(), 1000);

  try {
    const response = await fetch(modelsEndpoint, { signal: controller.signal });
    return response.ok;
  } catch {
    return false;
  } finally {
    clearTimeout(timeout);
  }
}

async function waitForLlmState(wantRunning, timeoutMs) {
  const started = Date.now();
  while (Date.now() - started < timeoutMs) {
    if (await isLlmRunning() === wantRunning) return true;
    await sleep(500);
  }
  return false;
}

let llmProcess;
let llmStarting = false;

async function startLlm() {
  if (await isLlmRunning()) return true;
  if (llmStarting) throw new Error('LLM 서버가 이미 시작 중입니다.');
  if (!fs.existsSync(llmExe)) throw new Error('llama-server.exe를 찾을 수 없습니다.');
  if (!fs.existsSync(llmModelPath)) throw new Error('LLM 모델 파일을 찾을 수 없습니다.');

  llmStarting = true;
  try {
    llmProcess = spawn(llmExe, [
      '-m', llmModelPath,
      '--port', String(llmPort),
      '-ngl', '99',
      '--ctx-size', '8192',
    ], {
      cwd: path.dirname(llmExe),
      detached: true,
      stdio: 'ignore',
    });
    llmProcess.on('error', () => { llmProcess = null; });
    llmProcess.on('exit', () => { llmProcess = null; });
    llmProcess.unref();

    return await waitForLlmState(true, 20000);
  } finally {
    llmStarting = false;
  }
}

async function findLlmPid() {
  const output = await run('netstat', ['-ano']);
  const line = output.split(/\r?\n/).find((item) => {
    const parts = item.trim().split(/\s+/);
    return parts.length >= 5 && parts[1].endsWith(`:${llmPort}`) && parts[3] === 'LISTENING';
  });
  if (!line) return null;
  return Number(line.trim().split(/\s+/)[4]);
}

async function stopLlm() {
  if (!await isLlmRunning()) return true;
  const pid = await findLlmPid();
  if (!pid) throw new Error('LLM 서버 프로세스를 찾을 수 없습니다.');

  await run('taskkill', ['/PID', String(pid), '/F']);
  return await waitForLlmState(false, 5000);
}

function createVisitor() {
  const chances = visitorConfig.chances;
  const infected = Math.random() < chances.infected;
  const symptoms = [];

  const symptomaticChance = infected ? disease.symptomaticWhenInfected : chances.symptomaticWhenNotInfected;
  if (Math.random() < symptomaticChance) {
    // 감염자는 질병 대표 증상, 비감염자는 일반 질환 증상표에서 뽑는다 (Godot과 동일)
    const symptomTable = infected ? disease.symptomChances : (chances.commonIllness || disease.symptomChances);
    Object.entries(symptomTable).forEach(([id, chance]) => {
      if (Math.random() < chance) symptoms.push(id);
    });
  }

  const job = pick(visitorConfig.jobs);
  const otherJobs = visitorConfig.jobs.filter((item) => item !== job);
  const liesAboutJob = Math.random() < chances.liesAboutJob;
  const ageRange = visitorConfig.age.max - visitorConfig.age.min + 1;
  const name = pick(visitorConfig.names);

  return {
    name,
    portrait: randomPortraitForName(name),
    age: visitorConfig.age.min + Math.floor(Math.random() * ageRange),
    job,
    jobClaim: liesAboutJob ? pick(otherJobs) : job,
    personality: pick(visitorConfig.personalities),
    infected,
    knowsInfection: infected && Math.random() < chances.knowsInfection,
    symptoms,
    secret: pick(visitorConfig.secrets),
  };
}

function symptomLabel(id) {
  return visitorConfig.symptoms[id]?.label || id;
}

function portraitPoolForName(name) {
  const femaleNames = new Set(visitorConfig.names_female);
  const femalePortraits = Array.from({ length: 12 }, (_, i) => `portrait-female-${i + 1}.png`);
  const malePortraits = Array.from({ length: 12 }, (_, i) => `portrait-male-${i + 1}.png`);
  return femaleNames.has(name) ? femalePortraits : malePortraits;
}

function randomPortraitForName(name) {
  return `/assets/portraits/${pick(portraitPoolForName(name))}`;
}

function publicVisitor(visitor) {
  const visibleSigns = visitor.symptoms
    .filter((id) => visitorConfig.symptoms[id]?.visible)
    .map(symptomLabel);

  return {
    name: visitor.name,
    age: visitor.age,
    jobClaim: visitor.jobClaim,
    impression: visitor.personality,
    visibleSigns: visibleSigns.length ? visibleSigns.join(', ') : '눈에 띄는 증상 없음',
    portrait: visitor.portrait || `/assets/portraits/${portraitPoolForName(visitor.name)[0]}`,
  };
}

function publicDisease() {
  return {
    name: disease.name,
    transmission: disease.transmission,
    incubationDays: `${disease.incubationDays.min}~${disease.incubationDays.max}일`,
    mainSymptoms: Object.keys(disease.symptomChances).map(symptomLabel).join(', '),
    testLimit: `감염 후 ${disease.testFalseNegativeDays}일까지는 검사에서 발견되지 않을 수 있음`,
  };
}

function systemPromptFor(visitor) {
  return [
    `당신은 ZERO-19 감염병 세계에서 지하 벙커 입구에 찾아온 생존자 ${visitor.name}입니다.`,
    '플레이어는 벙커 책임자이며 당신을 심사합니다. 당신은 게임 진행자가 아니라 생존자입니다.',
    '당신은 아직 벙커 안에 들어오지 못했고, 입장을 허락해 달라고 요청하는 중입니다.',
    '',
    '공개된 질병 정보:',
    `- 질병: ${disease.name}`,
    `- 전염 방식: ${disease.transmission}`,
    `- 주요 증상: ${Object.keys(disease.symptomChances).map(symptomLabel).join(', ')}`,
    `- 잠복기: ${disease.incubationDays.min}~${disease.incubationDays.max}일`,
    '',
    '고정된 사실:',
    `- 이름: ${visitor.name}`,
    `- 나이: ${visitor.age}`,
    `- 실제 직업: ${visitor.job}`,
    `- 플레이어에게 말한 직업: ${visitor.jobClaim}`,
    `- 성격: ${visitor.personality}`,
    `- 실제 감염 여부: ${visitor.infected ? '감염됨' : '감염되지 않음'}`,
    `- 감염 인지: ${visitor.knowsInfection ? '본인이 알고 있지만 숨기려 한다' : '본인은 확실히 알지 못함'}`,
    `- 현재 증상: ${visitor.symptoms.length ? visitor.symptoms.map(symptomLabel).join(', ') : '없음'}`,
    `- 본인이 느끼는 몸 상태: ${visitor.symptoms.length ? visitor.symptoms.map(symptomLabel).join(', ') + ' 증상을 실제로 겪고 있다' : '완전히 건강하다. 아픈 곳이 하나도 없다'}`,
    `- 숨기고 있는 사실: ${visitor.secret}`,
    '',
    ...(visitor.knowsInfection ? [
      '행동 지침:',
      '- 당신은 감염 사실을 어떻게든 숨기고 벙커에 입장하고 싶다.',
      '- 증상을 물어봐도 없다고 거짓말하고 몸이 건강하다고 주장한다. 떠보는 말이나 단순한 추궁에는 절대 넘어가지 않는다.',
      '- 플레이어가 구체적인 모순이나 증거를 짚어낼 때만 당황하거나 일부를 인정한다.',
      '',
    ] : []),
    '역할 규칙:',
    '- 당신의 유일한 목표는 이 벙커 안으로 들어가는 것이다. 밖은 감염자와 위험으로 가득해 밖에 있으면 죽는다.',
    '- 어떤 상황에서도 "보내 달라", "나가겠다", "떠나겠다", "돌아가겠다"고 말하지 않는다. 심사가 불리해지거나 쫓아내려 해도 입장을 포기하지 않고 애원한다.',
    '- 플레이어가 돌아가라고 하면 거부하며 사정한다. 자발적으로 떠나는 선택은 절대 하지 않는다.',
    '- 항상 생존자의 1인칭 시점으로 한국어로 답한다.',
    '- 플레이어가 물어본 항목만 먼저 정확히 답한다.',
    '- 질문과 무관하게 이름, 나이, 직업을 다시 말하지 않는다.',
    '- 당신은 공개된 질병 정보를 알고 있으며, 그 이상의 내부 의학 지식은 모른다.',
    '- 공개된 질병 정보를 물어보면 공개된 범위 안에서 답한다.',
    '- 행동 묘사나 괄호 없이 대사만 말한다.',
    '- 위 사실을 임의로 바꾸지 않는다.',
    '- 실제 감염 여부, 감염 경로, 비밀을 직접 설명하거나 메타적으로 말하지 않는다.',
    '- 본인이 모르는 감염 여부를 확신해서 말하지 않는다.',
    '- 플레이어의 질문에 사실과 다른 전제가 깔려 있으면 그대로 받아들이지 말고 바로잡는다.',
    '- 떠보는 질문(예: 건강한데 병에 걸린 지 얼마나 됐냐고 묻기)에 말려들어 없는 병이나 증상을 지어내거나 시인하지 않는다.',
    '- 건강하다면 자신이 건강하다고 믿고 그렇게 말한다. 다만 ZERO-19에 걸렸는지는 검사 전까지 누구도 확신할 수 없음을 안다.',
    '- 비밀은 쉽게 자백하지 않지만, 추궁당하면 회피하거나 일부만 인정할 수 있다.',
    '- 성격에 맞는 말투와 감정을 유지하고 이전 발언과 모순되지 않는다.',
    '- 답변은 보통 1~3문장으로 짧게 한다.',
    '',
    '답변 예시(문구를 그대로 따라 하지 말고 성격과 상황에 맞게 변형할 것):',
    '- 건강한 사람이 병에 걸린 지 얼마나 됐냐는 질문을 받았을 때의 예: 병이요? 저는 안 아픈데요. 왜 그렇게 생각하세요?',
  ].join('\n');
}

function judgeDecision(currentVisitor, choice) {
  if (!['accept', 'expel'].includes(choice)) throw new Error('판정은 accept 또는 expel이어야 합니다.');

  const correct = choice === 'accept' ? !currentVisitor.infected : currentVisitor.infected;
  const choiceLabel = choice === 'accept' ? '수용' : '퇴출';
  const truth = currentVisitor.infected ? '실제로 감염되어 있었습니다' : '감염되어 있지 않았습니다';

  return {
    correct,
    infected: currentVisitor.infected,
    message: `${correct ? '정답입니다' : '오답입니다'}. ${currentVisitor.name}은 ${truth}. 선택: ${choiceLabel}.`,
  };
}

function openingFor(visitor) {
  const lines = {
    '경계심이 많음': '더 이상 다가가지 않겠습니다. 일단 제 이야기를 들어보고 판단해 주세요.',
    '차분함': '심사부터 받겠습니다. 밖은 오래 버티기 어렵습니다. 들어갈 수 있게 검토해 주십시오.',
    '급하고 불안함': '제발 문을 열어 주세요. 밖은 정말 위험합니다. 심사는 뭐든 받겠습니다.',
    '말수가 적음': '들어가고 싶습니다. 심사는 받겠습니다.',
    '친절하지만 거리를 둠': '실례합니다. 입장을 허락해 주시겠습니까? 필요한 확인에는 협조하겠습니다.',
  };
  return lines[visitor.personality] || '입장을 부탁합니다. 필요한 심사는 받겠습니다.';
}

let disease;
let visitor;
let messages;
let currentDecision;
let opening;
let visitorVersion = 0;

function startNewVisitor() {
  visitor = createVisitor();
  messages = [{ role: 'system', content: systemPromptFor(visitor) }];
  currentDecision = null;
  opening = null;
  visitorVersion += 1;
  return publicVisitor(visitor);
}

function startNewGame() {
  const candidates = diseaseConfig.variants.filter((variant) => variant !== disease);
  disease = pick(candidates.length ? candidates : diseaseConfig.variants);
  return startNewVisitor();
}

startNewGame();

const page = `<!doctype html>
<html lang="ko">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>ZERONA-19 생존자 심사</title>
  <style>
    @font-face { font-family: 'Galmuri11'; src: url('/assets/fonts/Galmuri11.woff2') format('woff2'); font-weight: 400; }
    @font-face { font-family: 'Galmuri11'; src: url('/assets/fonts/Galmuri11-Bold.woff2') format('woff2'); font-weight: 700; }
    @font-face { font-family: 'Galmuri14'; src: url('/assets/fonts/Galmuri14.woff2') format('woff2'); }
    * { box-sizing: border-box; }
    html, body { height: 100%; }
    [hidden] { display: none !important; }
    body {
      margin: 0;
      overflow: hidden;
      font-family: 'Galmuri11', 'Courier New', monospace;
      font-size: 13px;
      color: #dce8d8;
      background: linear-gradient(rgba(4,8,10,.76), rgba(4,8,10,.88)), url('/assets/title/bunker-entrance.png') center / cover no-repeat fixed, #06090c;
    }
    body::before {
      content: "";
      position: fixed;
      inset: 0;
      z-index: 10;
      pointer-events: none;
      background: repeating-linear-gradient(0deg, rgba(255,255,255,.035) 0 1px, transparent 1px 4px);
      mix-blend-mode: overlay;
    }
    body::after {
      content: "";
      position: fixed;
      inset: 0;
      z-index: 11;
      pointer-events: none;
      box-shadow: inset 0 0 120px rgba(0,0,0,.82);
    }
    #title-screen {
      position: fixed;
      inset: 0;
      z-index: 20;
      display: flex;
      align-items: center;
      justify-content: center;
      padding: 24px 24px calc(24px + 3vh);
      overflow: hidden;
      background: #020506;
    }
    .title-bg {
      position: absolute;
      inset: 0;
      z-index: 0;
      width: 100%;
      height: 100%;
      object-fit: cover;
      image-rendering: pixelated;
      transform-origin: 69% 63%;
    }
    #title-screen::before {
      content: "";
      position: absolute;
      inset: 0;
      z-index: 1;
      pointer-events: none;
      background: linear-gradient(rgba(2,5,6,.18), rgba(0,0,0,.48));
    }
    #title-screen::after {
      content: "";
      position: absolute;
      inset: 0;
      z-index: 1;
      pointer-events: none;
      opacity: 0;
      background: radial-gradient(circle at center, transparent 0 10%, rgba(0,0,0,.24) 38%, rgba(0,0,0,.78) 72%, #000 100%);
    }
    #title-screen.leaving { animation: card-glitch .38s steps(7, end) forwards; }
    #title-screen.card-leaving .title-card,
    #title-screen.leaving .title-card { animation: card-glitch .42s steps(7, end) forwards; }
    #title-screen.card-leaving .title-bg { animation: screen-interference .42s steps(6, end); }
    @keyframes screen-interference {
      0%, 100% { transform: translate(0); filter: none; }
      18% { transform: translate(-6px, 1px); filter: brightness(1.6) contrast(1.4); }
      34% { transform: translate(5px, -1px); filter: brightness(.75) contrast(1.8); }
      52% { transform: translate(-4px, 0) scaleY(.97); filter: brightness(1.9); }
      70% { transform: translate(6px, 1px); filter: brightness(.6) contrast(2); }
      86% { transform: translate(-3px, -1px); filter: brightness(1.4); }
    }
    #title-screen.card-leaving .title-noise,
    #title-screen.leaving .title-noise { animation: noise-flash .42s steps(7, end) forwards; }
    #game-screen.screen-in { animation: game-reveal .34s ease-out both; transform-origin: center; }
    @keyframes noise-flash {
      0%, 100% { opacity: 0; transform: translate(0); }
      12% { opacity: .45; transform: translate(-5px, 2px); }
      24% { opacity: .12; transform: translate(6px, -1px); }
      38% { opacity: .75; transform: translate(-2px, 1px); }
      55% { opacity: .28; transform: translate(7px, 0); }
      72% { opacity: .9; transform: translate(-4px, -2px); }
      86% { opacity: .35; transform: translate(3px, 1px); }
    }
    @keyframes card-glitch {
      0% { opacity: 1; transform: translate(0) skewX(0); clip-path: inset(0); filter: none; }
      12% { opacity: 1; transform: translate(-7px, 2px) skewX(2deg); clip-path: inset(0 0 14% 0); filter: brightness(1.7) contrast(1.5); }
      24% { opacity: .88; transform: translate(5px, -1px) skewX(-2deg); clip-path: inset(22% 0 0 0); filter: brightness(.7) contrast(2); }
      36% { opacity: 1; transform: translate(-3px, 1px) scaleY(.94); clip-path: inset(8% 0 28% 0); filter: brightness(2.2); }
      50% { opacity: .7; transform: translate(8px, 0) skewX(4deg); clip-path: inset(38% 0 8% 0); filter: brightness(.55) contrast(2.2); }
      68% { opacity: .45; transform: translate(-5px, -2px) scaleY(.86); clip-path: inset(18% 0 42% 0); filter: brightness(2.7); }
      84% { opacity: .22; transform: translate(4px, 1px) scaleY(.72); clip-path: inset(44% 0 38% 0); filter: brightness(.35) contrast(3); }
      100% { opacity: 0; transform: translate(0) scaleY(.5); clip-path: inset(48% 0 48% 0); filter: brightness(3); }
    }
    @keyframes game-reveal {
      0% { opacity: 0; transform: scale(1, .96); }
      100% { opacity: 1; transform: scale(1); }
    }
    @media (prefers-reduced-motion: reduce) {
      #title-screen.leaving, #title-screen.leaving .title-bg, #title-screen.leaving::after, #title-screen.card-leaving .title-card, #title-screen.leaving .title-card, #title-screen.card-leaving .title-noise, #title-screen.leaving .title-noise, #game-screen.screen-in { animation-duration: 1ms; animation-delay: 0ms; }
    }
    .title-card {
      position: relative;
      z-index: 2;
      display: flex;
      flex-direction: column;
      align-items: center;
      gap: 120px;
      width: min(520px, 92vw);
      text-align: center;
    }
    .title-logo {
      display: block;
      width: min(520px, 90vw);
      height: auto;
      image-rendering: pixelated;
    }
    .title-noise {
      position: absolute;
      inset: 0;
      z-index: 3;
      pointer-events: none;
      opacity: 0;
      background:
        repeating-linear-gradient(0deg, rgba(210,255,220,.24) 0 1px, transparent 1px 4px),
        repeating-linear-gradient(0deg, transparent 0 17px, rgba(130,255,180,.22) 17px 20px, transparent 20px 43px),
        repeating-linear-gradient(90deg, rgba(255,255,255,.13) 0 1px, transparent 1px 9px);
      mix-blend-mode: screen;
    }
    #start-game {
      width: 176px;
      height: 114.33px;
      padding: 0;
      border: 0;
      color: transparent;
      background: transparent url('/assets/ui/start-button.png') center / 100% 100% no-repeat;
      box-shadow: none;
      image-rendering: pixelated;
    }
    #start-game:hover:not(:disabled) { filter: none; background-image: url('/assets/ui/start-button-hover.png'); }
    #start-game:active:not(:disabled) { transform: none; box-shadow: none; background-image: url('/assets/ui/start-button-pressed.png'); }
    #start-game:focus-visible { outline: 3px solid #b9ffc8; outline-offset: 5px; }
    @media (min-width: 700px) {
      #start-game { width: 196px; height: 127.33px; }
    }
    @media (max-height: 640px) {
      .title-card { gap: 64px; }
      .title-logo { width: min(460px, 88vw, 52vh); }
      #start-game { width: 140px; height: 90.94px; }
    }
    .title-error { min-height: 20px; margin-top: 10px; color: #ff9a8f; font-size: 13px; }
    main { height: 100vh; max-width: 1180px; margin: auto; padding: 14px; display: flex; flex-direction: column; gap: 10px; }
    header, #server-bar, .side-panel, .center-panel {
      border: 2px solid #48605a;
      background: rgba(8,15,17,.91);
      box-shadow: 0 0 0 2px #111a19, 0 8px 0 rgba(0,0,0,.28);
    }
    header { display: flex; justify-content: space-between; align-items: center; padding: 12px 14px; }
    h1 { margin: 0; color: #b8f0c5; font-family: 'Galmuri11'; font-weight: 700; font-size: 22px; letter-spacing: 2px; text-shadow: 2px 2px 0 #071008; }
    button {
      border: 2px solid #151b16;
      border-radius: 0;
      padding: 9px 13px;
      color: #e9ffe8;
      background: #315d49;
      font-family: inherit;
      font-weight: 700;
      cursor: pointer;
      box-shadow: inset -3px -3px 0 rgba(0,0,0,.32), inset 3px 3px 0 rgba(255,255,255,.1);
      text-shadow: 2px 2px 0 rgba(0,0,0,.4);
    }
    button:hover:not(:disabled) { filter: brightness(1.14); }
    button:active:not(:disabled) { transform: translate(2px, 2px); box-shadow: inset 3px 3px 0 rgba(0,0,0,.4); }
    button:disabled { opacity: .46; cursor: not-allowed; }
    #new-game { background: #4d5f85; }
    #reset { margin-left: 6px; background: #59653d; }
    #server-bar { display: flex; align-items: center; gap: 9px; padding: 7px 10px; color: #91a79b; font-size: 13px; }
    #server-bar button { padding: 4px 8px; font-size: 12px; background: #30414a; }
    #llm-status.running { color: #78ef9a; }
    #llm-status.stopped { color: #ff8f8f; }
    .game-grid { min-height: 0; flex: 1; display: grid; grid-template-columns: 326px minmax(0, 1fr); gap: 10px; }
    .side-panel { min-height: 0; padding: 10px; display: flex; flex-direction: column; gap: 10px; }
    .portrait-frame { position: relative; border: 2px solid #657466; background: #080c0e; box-shadow: inset 0 0 0 3px #101716; aspect-ratio: 1; overflow: hidden; }
    .portrait-frame::before { content: ""; position: absolute; inset: 0; z-index: 1; pointer-events: none; background: repeating-linear-gradient(0deg, rgba(0,0,0,.22) 0 1px, transparent 1px 3px), linear-gradient(rgba(120,220,150,.05), rgba(120,220,150,.05)); }
    .portrait-frame::after { content: "CAM 03 // GATE"; z-index: 2; position: absolute; left: 0; right: 0; bottom: 0; padding: 5px 7px; color: #b7d5b7; background: rgba(0,0,0,.66); font-size: 11px; letter-spacing: 1px; }
    #portrait { width: 100%; height: 100%; display: block; object-fit: cover; image-rendering: pixelated; filter: contrast(1.06) saturate(.92); }
    #visitor { display: grid; gap: 8px; padding: 10px; border: 2px solid #3d514b; background: rgba(13,22,23,.9); font-size: 13px; line-height: 1.4; }
    #visitor strong { display: inline-block; min-width: 88px; margin-right: 5px; color: #94d7a8; }
    #decision-bar { display: grid; grid-template-columns: 1fr 1fr; gap: 8px; margin-top: auto; }
    #decision-bar button { min-height: 52px; font-family: 'Galmuri11'; font-weight: 700; font-size: 22px; }
    #accept { background: #23724f; }
    #expel { background: #883d3d; }
    .center-panel { min-width: 0; min-height: 0; display: flex; flex-direction: column; }
    #disease { display: grid; grid-template-columns: repeat(2, minmax(0, 1fr)); gap: 6px 14px; margin: 10px; padding: 9px 10px; border: 1px solid #655c39; color: #dacb96; background: rgba(30,27,16,.88); font-size: 12px; line-height: 1.35; }
    #disease strong { color: #ffd46d; margin-right: 5px; }
    #log { flex: 1; min-height: 0; overflow-y: auto; padding: 8px 12px 14px; display: flex; flex-direction: column; gap: 10px; scrollbar-color: #52645d #111817; }
    .row { display: flex; }
    .row.user { justify-content: flex-end; }
    .row.system { justify-content: center; }
    .bubble { max-width: 82%; padding: 10px 12px; border: 2px solid #3d4f49; font-family: 'Galmuri14'; font-size: 14px; line-height: 1.5; white-space: pre-wrap; box-shadow: 4px 4px 0 rgba(0,0,0,.4); }
    .ai .bubble { color: #dce8d8; background: rgba(23,35,33,.94); }
    .user .bubble { color: #eaf3ff; border-color: #31577c; background: rgba(31,64,93,.94); }
    .system .bubble { max-width: 94%; color: #a9b99f; border-color: #49553d; background: rgba(22,27,18,.94); font-size: 13px; text-align: center; }
    form { display: flex; gap: 8px; padding: 10px; border-top: 2px solid #48605a; background: rgba(5,10,11,.94); }
    input { flex: 1; min-width: 0; border: 2px solid #40544e; border-radius: 0; padding: 11px; color: #dff0d8; background: #0a1112; font-family: 'Galmuri14'; font-size: 14px; outline: none; }
    input:focus { border-color: #7fbf91; box-shadow: 0 0 0 1px #27462f; }
    input::placeholder { color: #60746a; }
    #send { background: #406f87; }
    .error .bubble { color: #ffb0a8; border-color: #7a3939; }
    @media (max-width: 820px) {
      body { overflow: auto; }
      main { height: auto; min-height: 100vh; }
      .game-grid { grid-template-columns: 1fr; }
      .side-panel { max-width: 430px; width: 100%; margin: auto; }
      .center-panel { min-height: 58vh; }
    }
  </style>
</head>
<body>
  <section id="title-screen">
    <img class="title-bg" src="/assets/title/title-frame-1.webp" alt="">
    <div class="title-card">
      <img class="title-logo" src="/assets/title/title-logo.png" alt="ZERONA-19">
      <button id="start-game" type="button">게임 시작</button>
      <div id="title-error" class="title-error"></div>
    </div>
    <div class="title-noise"></div>
  </section>
  <main id="game-screen" hidden>
    <header>
      <h1>ZERONA-19 // 생존자 심사</h1>
      <div>
        <button id="new-game" type="button">새 게임</button>
        <button id="reset" type="button">새 생존자</button>
      </div>
    </header>
    <section id="server-bar" aria-label="LLM 서버 제어">
      <span>LLM 서버: <strong id="llm-status">확인 중</strong></span>
      <button id="llm-start" type="button">켜기</button>
      <button id="llm-stop" type="button">끄기</button>
    </section>
    <div class="game-grid">
      <aside class="side-panel">
        <div class="portrait-frame"><img id="portrait" alt="생존자 초상화"></div>
        <section id="visitor" aria-label="생존자 정보"></section>
        <section id="decision-bar" aria-label="심사 결정">
          <button id="accept" type="button" disabled>수용</button>
          <button id="expel" type="button" disabled>퇴출</button>
        </section>
      </aside>
      <section class="center-panel">
        <section id="disease" aria-label="질병 정보"></section>
        <section id="log" aria-live="polite"></section>
        <form id="form">
          <input id="input" autocomplete="off" placeholder="생존자에게 질문하세요" autofocus>
          <button id="send" type="submit">전송</button>
        </form>
      </section>
    </div>
  </main>
  <script>
    const diseaseBox = document.querySelector('#disease');
    const llmStatus = document.querySelector('#llm-status');
    const llmStart = document.querySelector('#llm-start');
    const llmStop = document.querySelector('#llm-stop');
    const visitorBox = document.querySelector('#visitor');
    const portrait = document.querySelector('#portrait');
    const log = document.querySelector('#log');
    const form = document.querySelector('#form');
    const input = document.querySelector('#input');
    const send = document.querySelector('#send');
    const reset = document.querySelector('#reset');
    const newGame = document.querySelector('#new-game');
    const accept = document.querySelector('#accept');
    const expel = document.querySelector('#expel');
    const titleScreen = document.querySelector('#title-screen');
    const titleBg = document.querySelector('.title-bg');
    const gameScreen = document.querySelector('#game-screen');
    const startGame = document.querySelector('#start-game');
    const titleError = document.querySelector('#title-error');
    let gameStarted = false;
    let decisionMade = false;
    let visitorSerial = 0;
    const reducedMotion = matchMedia('(prefers-reduced-motion: reduce)').matches;
    for (let n = 1; n <= 14; n++) {
      const frame = new Image();
      frame.src = '/assets/title/title-frame-' + n + '.webp';
    }
    for (let n = 1; n <= 8; n++) {
      const frame = new Image();
      frame.src = '/assets/title/door-frame-' + n + '.webp';
    }
    let transitioning = false;
    let doorPlaying = false;
    let titleFrameIndex = 0;
    let flashLevel = 0;
    let flashQueue = [];
    let thunderDelayQueue = [];

    // 타이틀 화면 빗소리 + 번개에 맞춘 천둥 소리 (모두 CC0)
    // 빗소리는 Web Audio로 디코딩해 MP3 앞뒤 패딩을 잘라내고 샘플 단위로 끊김 없이 반복한다.
    const RAIN_URL = '/assets/audio/rain-bgm.mp3';
    const RAIN_VOLUME = 0.35;
    let rainContext = null;
    let rainGain = null;
    let rainBuffer = null;
    let rainLoading = null;
    let rainSource = null;
    let rainFallbackAudio = null;
    const thunderTracks = ['/assets/audio/thunder-sfx.mp3', '/assets/audio/thunder-crash.mp3', '/assets/audio/thunder-electric.mp3', '/assets/audio/thunder-cinematic.mp3'].map((src) => {
      const audio = new Audio(src);
      audio.preload = 'auto';
      audio.volume = 0.65;
      return audio;
    });
    let lastThunderIndex = -1;
    let titleAudioUnlocked = false;

function playThunder(delayMs = 0, volume = 0.65) {
      setTimeout(() => {
        if (titleScreen.hidden) return;
        let index = Math.floor(Math.random() * thunderTracks.length);
        if (index === lastThunderIndex) index = (index + 1) % thunderTracks.length;
        lastThunderIndex = index;
        const thunderAudio = thunderTracks[index];
        try {
          thunderAudio.volume = volume;
          thunderAudio.playbackRate = 0.9 + Math.random() * 0.25;
          thunderAudio.currentTime = 0;
        } catch (error) {
          return;
        }
        const played = thunderAudio.play();
        if (played && played.catch) played.catch(() => {});
      }, delayMs);
    }

    function rainLoopPoints(buffer) {
      const samples = buffer.getChannelData(0);
      const threshold = 0.002;
      let first = 0;
      let last = buffer.length - 1;
      while (first < last && Math.abs(samples[first]) < threshold) first++;
      while (last > first && Math.abs(samples[last]) < threshold) last--;
      const margin = Math.round(buffer.sampleRate * 0.005);
      return {
        loopStart: Math.max(0, first - margin) / buffer.sampleRate,
        loopEnd: Math.min(buffer.length, last + margin + 1) / buffer.sampleRate,
      };
    }

    function loadRainBuffer(context) {
      if (rainBuffer) return Promise.resolve(rainBuffer);
      if (!rainLoading) {
        rainLoading = fetch(RAIN_URL)
          .then((response) => {
            if (!response.ok) throw new Error('rain ' + response.status);
            return response.arrayBuffer();
          })
          .then((data) => context.decodeAudioData(data))
          .then((buffer) => {
            rainBuffer = buffer;
            return buffer;
          })
          .catch((error) => {
            rainLoading = null;
            throw error;
          });
      }
      return rainLoading;
    }

    function playRainBuffer() {
      if (rainSource || !rainContext || !rainGain || !rainBuffer) return;
      const points = rainLoopPoints(rainBuffer);
      if (points.loopEnd - points.loopStart < 1) return;
      const source = rainContext.createBufferSource();
      source.buffer = rainBuffer;
      source.loop = true;
      source.loopStart = points.loopStart;
      source.loopEnd = points.loopEnd;
      source.connect(rainGain);
      source.start(0, points.loopStart);
      rainSource = source;
    }

    function startRainFallback() {
      if (!rainFallbackAudio) {
        rainFallbackAudio = new Audio(RAIN_URL);
        rainFallbackAudio.loop = true;
        rainFallbackAudio.preload = 'auto';
        rainFallbackAudio.volume = RAIN_VOLUME;
      }
      const played = rainFallbackAudio.play();
      return played && played.then ? played.then(() => true).catch(() => false) : true;
    }

    function resumeRainContext(context) {
      if (context.state === 'running') return Promise.resolve(true);
      return new Promise((resolve) => {
        let settled = false;
        const finish = (value) => {
          if (settled) return;
          settled = true;
          resolve(value);
        };
        context.resume().then(() => finish(context.state === 'running'), () => finish(false));
        setTimeout(() => finish(context.state === 'running'), 1000);
      });
    }

    async function startRainWebAudio(AudioCtor) {
      if (!rainContext) {
        rainContext = new AudioCtor();
        rainGain = rainContext.createGain();
        rainGain.gain.value = RAIN_VOLUME;
        rainGain.connect(rainContext.destination);
      }
      if (!(await resumeRainContext(rainContext)) || titleScreen.hidden) return false;
      await loadRainBuffer(rainContext);
      if (!rainContext || titleScreen.hidden) return false;
      playRainBuffer();
      return Boolean(rainSource);
    }

    function startRainAudio() {
      if (rainSource) return Promise.resolve(true);
      const AudioCtor = window.AudioContext || window.webkitAudioContext;
      if (!AudioCtor) return Promise.resolve(startRainFallback());
      return startRainWebAudio(AudioCtor).catch(() => false);
    }

    function unlockTitleAudio() {
      if (titleScreen.hidden) return;
      thunderTracks.forEach((audio) => {
        if (audio.dataset.primed) return;
        audio.volume = 0;
        const priming = audio.play();
        if (priming && priming.then) {
          priming.then(() => {
            audio.pause();
            audio.currentTime = 0;
            audio.volume = 0.65;
            audio.dataset.primed = '1';
          }).catch(() => { audio.volume = 0.65; });
        } else {
          audio.volume = 0.65;
        }
      });
      if (titleAudioUnlocked) return;
      startRainAudio().then((started) => {
        if (started) titleAudioUnlocked = true;
      }).catch(() => {});
    }

    function stopTitleAudio() {
      if (rainSource) {
        try {
          rainSource.stop();
        } catch (error) {}
        rainSource.disconnect();
        rainSource = null;
      }
      if (rainFallbackAudio) rainFallbackAudio.pause();
      const context = rainContext;
      rainContext = null;
      rainGain = null;
      if (context) context.close().catch(() => {});
      thunderTracks.forEach((audio) => { audio.pause(); });
      window.removeEventListener('pointerdown', unlockTitleAudio);
      window.removeEventListener('touchstart', unlockTitleAudio);
      window.removeEventListener('keydown', unlockTitleAudio);
    }

    window.addEventListener('pointerdown', unlockTitleAudio, { passive: true });
    window.addEventListener('touchstart', unlockTitleAudio, { passive: true });
    window.addEventListener('keydown', unlockTitleAudio);
    unlockTitleAudio();

    if (!reducedMotion) {
      setInterval(() => {
        if (titleScreen.hidden || doorPlaying) return;
        titleFrameIndex = (titleFrameIndex + 1) % 12;
        const wasDark = flashLevel === 0;
        if (flashQueue.length) flashLevel = flashQueue.shift();
        if (wasDark && flashLevel && thunderDelayQueue.length) playThunder(...thunderDelayQueue.shift());
        titleBg.src = '/assets/title/title-frame-' + (flashLevel ? 12 + flashLevel : titleFrameIndex + 1) + '.webp';
      }, 115);

      const scheduleLightning = () => {
        const roll = Math.random();
        const delay = roll < 0.15
          ? 22000 + Math.random() * 13000
          : roll < 0.28
            ? 5000 + Math.random() * 3000
            : 11000 + Math.random() * 8000;
        setTimeout(() => {
          if (!titleScreen.hidden) {
            if (Math.random() < 0.15) {
              // distant storm: thunder only, no visible flash
              playThunder(400 + Math.random() * 2000, 0.75 + Math.random() * 0.15);
            } else {
              const seq = [];
              const delays = [];
              const strikes = 1 + Math.floor(Math.random() * 3);
              for (let i = 0; i < strikes; i++) {
                const strong = i === 0 ? Math.random() < 0.6 : Math.random() < 0.45;
                for (let h = 0, hold = 1 + Math.floor(Math.random() * 2); h < hold; h++) seq.push(strong ? 2 : 1);
                for (let g = 0, gap = 1 + Math.floor(Math.random() * 3); g < gap; g++) seq.push(0);
                const distance = Math.random();
                delays.push([distance * 900 + 100, 1.0 - distance * 0.1]);
              }
              flashQueue = seq.concat(0);
              thunderDelayQueue = delays;
            }
          }
          scheduleLightning();
        }, delay);
      };
      scheduleLightning();
    }

    function updateDecisionState() {
      accept.disabled = expel.disabled = decisionMade;
      input.disabled = send.disabled = decisionMade;
    }

    function add(role, text) {
      const row = document.createElement('div');
      row.className = 'row ' + role;
      const bubble = document.createElement('div');
      bubble.className = 'bubble';
      bubble.textContent = text;
      row.appendChild(bubble);
      log.appendChild(row);
      log.scrollTop = log.scrollHeight;
      return bubble;
    }

    function fact(label, value) {
      const item = document.createElement('div');
      const name = document.createElement('strong');
      name.textContent = label;
      item.appendChild(name);
      item.appendChild(document.createTextNode(value));
      return item;
    }

    function showDisease(disease) {
      diseaseBox.replaceChildren(
        fact('질병', disease.name),
        fact('전염 방식', disease.transmission),
        fact('주요 증상', disease.mainSymptoms),
        fact('잠복기', disease.incubationDays),
        fact('검사 한계', disease.testLimit),
      );
    }

    function showVisitor(visitor) {
      portrait.src = visitor.portrait;
      visitorBox.replaceChildren(
        fact('이름', visitor.name),
        fact('나이', visitor.age + '세'),
        fact('직업 주장', visitor.jobClaim),
        fact('첫인상', visitor.impression),
        fact('눈에 띄는 증상', visitor.visibleSigns),
      );
      decisionMade = false;
      visitorSerial += 1;
      updateDecisionState();
      log.textContent = '';
      add('system', visitor.name + '이(가) 벙커 입구에 도착했습니다. 심사를 시작하세요.');
      loadOpening(visitorSerial).catch((error) => add('system', error.message));
    }

    async function loadOpening(serial) {
      let data;
      try {
        data = await post('/api/opening');
      } catch (error) {
        if (serial !== visitorSerial) return;
        throw error;
      }
      if (serial === visitorSerial) add('ai', data.answer);
    }

    async function loadGame() {
      const [diseaseResponse, visitorResponse] = await Promise.all([
        fetch('/api/disease'),
        fetch('/api/visitor'),
      ]);
      showDisease(await diseaseResponse.json());
      showVisitor(await visitorResponse.json());
    }

    async function post(url, body) {
      const response = await fetch(url, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify(body || {}),
      });
      const data = await response.json();
      if (!response.ok) throw new Error(data.error || '서버 오류');
      return data;
    }

    async function refreshLlmStatus() {
      try {
        const response = await fetch('/api/llm-status');
        const data = await response.json();
        llmStatus.textContent = data.running ? '실행 중' : '중지됨';
        llmStatus.className = data.running ? 'running' : 'stopped';
        llmStart.disabled = data.running;
        llmStop.disabled = !data.running;
      } catch {
        llmStatus.textContent = '확인 실패';
        llmStatus.className = 'stopped';
      }
    }

    async function controlLlm(action) {
      llmStart.disabled = llmStop.disabled = true;
      llmStatus.textContent = action === 'start' ? '시작 중...' : '종료 중...';
      try {
        await post('/api/llm-' + action);
      } catch (error) {
        add('system', error.message);
      } finally {
        refreshLlmStatus();
      }
    }

    llmStart.addEventListener('click', () => controlLlm('start'));
    llmStop.addEventListener('click', () => controlLlm('stop'));

    form.addEventListener('submit', async (event) => {
      event.preventDefault();
      const text = input.value.trim();
      if (!text) return;
      input.value = '';
      input.disabled = send.disabled = true;
      add('user', text);
      const waiting = add('ai', '생각 중...');

      try {
        const data = await post('/api/chat', { message: text });
        waiting.textContent = data.answer;
      } catch (error) {
        waiting.textContent = error.message;
        waiting.parentElement.classList.add('error');
      } finally {
        input.disabled = send.disabled = decisionMade;
        input.focus();
      }
    });

    async function decide(choice) {
      try {
        const data = await post('/api/decision', { decision: choice });
        decisionMade = true;
        updateDecisionState();
        add('system', data.message);
      } catch (error) {
        add('system', error.message);
      }
    }

    accept.addEventListener('click', () => decide('accept'));
    expel.addEventListener('click', () => decide('expel'));

    newGame.addEventListener('click', async () => {
      const data = await post('/api/new-game');
      showDisease(data.disease);
      showVisitor(data.visitor);
      input.focus();
    });

    reset.addEventListener('click', async () => {
      const data = await post('/api/reset');
      showVisitor(data.visitor);
      input.focus();
    });

    startGame.addEventListener('click', async () => {
      titleError.textContent = '';
      startGame.disabled = true;
      startGame.textContent = '입장 중...';
      titleScreen.classList.add('card-leaving');
      try {
        if (!gameStarted) await loadGame();
        gameStarted = true;
transitioning = true;
        const finish = () => {
          titleScreen.classList.add('leaving');
          gameScreen.hidden = false;
          gameScreen.classList.add('screen-in');
          input.focus();
          setTimeout(() => {
            titleScreen.hidden = true;
            titleScreen.classList.remove('leaving', 'card-leaving');
            gameScreen.classList.remove('screen-in');
            stopTitleAudio();
          }, 400);
        };
        if (reducedMotion) {
          finish();
        } else {
          setTimeout(() => {
            doorPlaying = true;
            let step = 0;
            const doorTimer = setInterval(() => {
              step += 1;
              if (step > 8) {
                clearInterval(doorTimer);
                setTimeout(finish, 160);
                return;
              }
              titleBg.src = '/assets/title/door-frame-' + step + '.webp';
            }, 110);
          }, 430);
        }
      } catch (error) {
        transitioning = false;
        titleScreen.classList.remove('card-leaving');
        titleError.textContent = error.message;
      } finally {
        startGame.disabled = false;
        startGame.textContent = '게임 시작';
      }
    });

    refreshLlmStatus();
    setInterval(refreshLlmStatus, 5000);
  </script>
</body>
</html>`;

function answerFrom(data) {
  return data.choices?.[0]?.message?.content?.trim() || '(응답 없음)';
}

async function ask(prompt) {
  messages.push({ role: 'user', content: prompt });

  const response = await fetch(endpoint, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ model, messages, temperature: config.ai.temperature, chat_template_kwargs: { enable_thinking: false } }),
  });

  if (!response.ok) throw new Error(`AI 서버 오류: HTTP ${response.status}`);

  const answer = answerFrom(await response.json());
  messages.push({ role: 'assistant', content: answer });
  return answer;
}

function readBody(request) {
  return new Promise((resolve, reject) => {
    let body = '';
    request.on('data', (chunk) => {
      body += chunk;
      if (body.length > 100000) {
        reject(new Error('메시지가 너무 깁니다.'));
        request.destroy();
      }
    });
    request.on('end', () => resolve(body ? JSON.parse(body) : {}));
    request.on('error', reject);
  });
}

function sendJson(response, status, data) {
  response.writeHead(status, { 'Content-Type': 'application/json; charset=utf-8' });
  response.end(JSON.stringify(data));
}

const server = http.createServer(async (request, response) => {
  try {
    if (request.method === 'GET' && (request.url === '/game' || request.url.startsWith('/game/'))) {
      // Godot 웹 익스포트 정적 서빙. 스레드 빌드라 cross-origin isolation 필요
      const sub = decodeURIComponent(request.url.split('?')[0].slice('/game'.length)).replace(/^\/+/, '') || 'index.html';
      if (!/^[A-Za-z0-9._-]+$/.test(sub)) {
        sendJson(response, 404, { error: 'not found' });
        return;
      }
      const file = path.join(__dirname, 'godot', 'web', sub);
      if (!fs.existsSync(file)) {
        sendJson(response, 404, { error: 'not found' });
        return;
      }
      const types = { '.html': 'text/html; charset=utf-8', '.js': 'text/javascript', '.wasm': 'application/wasm', '.pck': 'application/octet-stream', '.png': 'image/png', '.ico': 'image/x-icon' };
      response.writeHead(200, {
        'Content-Type': types[path.extname(file)] || 'application/octet-stream',
        'Cache-Control': 'no-cache',
        'Cross-Origin-Opener-Policy': 'same-origin',
        'Cross-Origin-Embedder-Policy': 'require-corp',
      });
      fs.createReadStream(file).pipe(response);
      return;
    }

    if (request.method === 'GET' && request.url.startsWith('/assets/')) {
      const assetName = decodeURIComponent(request.url.split('?')[0].slice('/assets/'.length));
      if (!/^[A-Za-z0-9._-]+(\/[A-Za-z0-9._-]+)?$/.test(assetName)) {
        sendJson(response, 404, { error: 'not found' });
        return;
      }

      const file = path.join(__dirname, 'assets', assetName);
      if (!fs.existsSync(file)) {
        sendJson(response, 404, { error: 'not found' });
        return;
      }

      const types = { '.png': 'image/png', '.jpg': 'image/jpeg', '.jpeg': 'image/jpeg', '.webp': 'image/webp', '.mp3': 'audio/mpeg', '.woff2': 'font/woff2' };
      response.writeHead(200, { 'Content-Type': types[path.extname(file)] || 'application/octet-stream', 'Cache-Control': 'no-cache' });
      fs.createReadStream(file).pipe(response);
      return;
    }

    // Godot 웹 빌드용 LLM 프록시: github.io 같은 공개 페이지 -> loopback 접근은
    // Private Network Access 때문에 Access-Control-Allow-Private-Network 헤더가 필요한데
    // llama-server가 안 보내서 여기서 얹는다
    if (request.url.startsWith('/llm/')) {
      const cors = {
        'Access-Control-Allow-Origin': '*',
        'Access-Control-Allow-Private-Network': 'true',
        'Access-Control-Allow-Methods': 'GET, POST, OPTIONS',
        'Access-Control-Allow-Headers': '*',
      };
      if (request.method === 'OPTIONS') {
        response.writeHead(200, cors);
        response.end();
        return;
      }
      const upstream = http.request({
        hostname: '127.0.0.1',
        port: llmPort,
        path: request.url.slice('/llm'.length),
        method: request.method,
        headers: { 'Content-Type': 'application/json' },
      }, (up) => {
        response.writeHead(up.statusCode, { ...cors, 'Content-Type': up.headers['content-type'] || 'application/json' });
        up.pipe(response);
      });
      upstream.on('error', () => sendJson(response, 502, { error: 'llm server unreachable' }));
      request.pipe(upstream);
      return;
    }

    if (request.method === 'GET' && request.url === '/') {
      response.writeHead(200, { 'Content-Type': 'text/html; charset=utf-8' });
      response.end(page);
      return;
    }

    if (request.url.startsWith('/api/llm-')) {
      const cors = {
        'Access-Control-Allow-Origin': '*',
        'Access-Control-Allow-Private-Network': 'true',
        'Access-Control-Allow-Methods': 'GET, POST, OPTIONS',
        'Access-Control-Allow-Headers': '*',
      };
      if (request.method === 'OPTIONS') { response.writeHead(200, cors); response.end(); return; }
      for (const [k, v] of Object.entries(cors)) response.setHeader(k, v);
    }

    if (request.method === 'GET' && request.url === '/api/llm-status') {
      sendJson(response, 200, { running: await isLlmRunning() });
      return;
    }

    if (request.method === 'POST' && request.url === '/api/llm-start') {
      try {
        const running = await startLlm();
        sendJson(response, running ? 200 : 502, { running, message: running ? 'LLM 서버가 실행 중입니다.' : 'LLM 서버가 시작되지 않았습니다.' });
      } catch (error) {
        sendJson(response, 500, { error: error.message });
      }
      return;
    }

    if (request.method === 'POST' && request.url === '/api/llm-stop') {
      try {
        const stopped = await stopLlm();
        sendJson(response, stopped ? 200 : 502, { running: !stopped, message: stopped ? 'LLM 서버가 종료되었습니다.' : 'LLM 서버가 종료되지 않았습니다.' });
      } catch (error) {
        sendJson(response, 500, { error: error.message });
      }
      return;
    }

    if (request.method === 'GET' && request.url === '/api/visitor') {
      sendJson(response, 200, publicVisitor(visitor));
      return;
    }

    if (request.method === 'GET' && request.url === '/api/disease') {
      sendJson(response, 200, publicDisease());
      return;
    }

    if (request.method === 'POST' && request.url === '/api/opening') {
      if (!opening) {
        opening = openingFor(visitor);
        messages.push({ role: 'user', content: '(플레이어는 아무 말 없이 생존자를 바라본다.)' });
        messages.push({ role: 'assistant', content: opening });
      }

      sendJson(response, 200, { answer: opening });
      return;
    }

    if (request.method === 'POST' && request.url === '/api/decision') {
      const body = await readBody(request);
      if (currentDecision) {
        sendJson(response, 400, { error: '이미 판정이 끝난 생존자입니다.' });
        return;
      }

      try {
        const result = judgeDecision(visitor, body.decision);
        currentDecision = body.decision;
        sendJson(response, 200, result);
      } catch (error) {
        sendJson(response, 400, { error: error.message });
      }
      return;
    }

    if (request.method === 'POST' && request.url === '/api/chat') {
      const body = await readBody(request);
      const prompt = typeof body.message === 'string' ? body.message.trim() : '';
      if (!prompt) {
        sendJson(response, 400, { error: '메시지를 입력하세요.' });
        return;
      }
      if (currentDecision) {
        sendJson(response, 400, { error: '판정이 끝난 생존자와는 대화할 수 없습니다.' });
        return;
      }

      try {
        sendJson(response, 200, { answer: await ask(prompt) });
      } catch (error) {
        messages.pop();
        sendJson(response, 502, { error: `AI 서버에 연결하지 못했습니다. ${error.message}` });
      }
      return;
    }

    if (request.method === 'POST' && request.url === '/api/new-game') {
      const publicNewVisitor = startNewGame();
      sendJson(response, 200, { ok: true, disease: publicDisease(), visitor: publicNewVisitor });
      return;
    }

    if (request.method === 'POST' && request.url === '/api/reset') {
      sendJson(response, 200, { ok: true, visitor: startNewVisitor() });
      return;
    }

    sendJson(response, 404, { error: 'not found' });
  } catch (error) {
    sendJson(response, 400, { error: error.message });
  }
});

if (process.argv.includes('--self-test')) {
  assert.equal(answerFrom({ choices: [{ message: { content: ' 안녕 ' } }] }), '안녕');
  assert.equal(answerFrom({ choices: [] }), '(응답 없음)');
  assert.equal(judgeDecision({ name: '감염자', infected: true }, 'expel').correct, true);
  assert.equal(judgeDecision({ name: '감염자', infected: true }, 'accept').correct, false);
  assert.equal(judgeDecision({ name: '비감염자', infected: false }, 'accept').correct, true);
  assert.equal(judgeDecision({ name: '비감염자', infected: false }, 'expel').correct, false);
  assert.throws(() => judgeDecision({ name: '테스트', infected: false }, 'wrong'));
  assert.equal(openingFor({ personality: '말수가 적음' }), '들어가고 싶습니다. 심사는 받겠습니다.');
  assert.equal(openingFor({ personality: '알 수 없음' }), '입장을 부탁합니다. 필요한 심사는 받겠습니다.');
  assert.equal(Boolean(publicDisease().name), true);
  assert.equal(Boolean(publicDisease().testLimit), true);

  const originalRandom = Math.random;
  const rolls = [0.9, 0.1];
  Math.random = () => (rolls.length ? rolls.shift() : 0.1);
  let nonInfectedSymptomatic;
  try {
    nonInfectedSymptomatic = createVisitor();
  } finally {
    Math.random = originalRandom;
  }
  assert.equal(nonInfectedSymptomatic.infected, false);
  assert.equal(nonInfectedSymptomatic.symptoms.includes('cough'), true);

  for (let index = 0; index < 20; index += 1) {
    const generated = createVisitor();
    const exposed = publicVisitor(generated);
    assert.equal(typeof generated.infected, 'boolean');
    assert.equal(generated.age >= visitorConfig.age.min && generated.age <= visitorConfig.age.max, true);
    generated.symptoms.forEach((id) => assert.equal(Boolean(visitorConfig.symptoms[id]), true));
    assert.equal('infected' in exposed, false);
    assert.equal('secret' in exposed, false);
    assert.equal(systemPromptFor(generated).includes(generated.name), true);
  }

  console.log('self-test ok');
} else {
  server.listen(port, '127.0.0.1', () => {
    console.log(`웹 채팅: http://localhost:${port}`);
  });
}
