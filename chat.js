const readline = require('node:readline');
const assert = require('node:assert/strict');

const endpoint = process.env.LLM_URL || 'http://localhost:8085/v1/chat/completions';
const model = process.env.LLM_MODEL || 'local-model';
const messages = [
  {
    role: 'system',
    content: '당신은 한국어로 간결하게 답하는 AI입니다.',
  },
];

function answerFrom(data) {
  return data.choices?.[0]?.message?.content?.trim() || '(응답 없음)';
}

async function ask(prompt) {
  messages.push({ role: 'user', content: prompt });

  const response = await fetch(endpoint, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ model, messages, temperature: 0.7 }),
  });

  if (!response.ok) {
    throw new Error(`AI 서버 오류: HTTP ${response.status}`);
  }

  const answer = answerFrom(await response.json());
  messages.push({ role: 'assistant', content: answer });
  return answer;
}

async function chat() {
  const rl = readline.createInterface({ input: process.stdin, output: process.stdout });
  console.log('ZERONA-19 AI 채팅 테스트 (/reset 초기화, /exit 종료)');

  rl.setPrompt('\n당신: ');
  rl.prompt();

  for await (const input of rl) {
    const prompt = input.trim();

    if (prompt === '/exit') break;
    if (!prompt) {
      rl.prompt();
      continue;
    }
    if (prompt === '/reset') {
      messages.length = 1;
      console.log('대화를 초기화했습니다.');
      rl.prompt();
      continue;
    }

    try {
      console.log(`AI: ${await ask(prompt)}`);
    } catch (error) {
      messages.pop();
      console.error(`${error.message}\n서버가 꺼져 있다면 start-chat.bat을 다시 실행하세요.`);
    }

    rl.prompt();
  }

  rl.close();
}

if (process.argv.includes('--self-test')) {
  assert.equal(answerFrom({ choices: [{ message: { content: ' 안녕 ' } }] }), '안녕');
  assert.equal(answerFrom({ choices: [] }), '(응답 없음)');
  console.log('self-test ok');
} else {
  chat();
}
