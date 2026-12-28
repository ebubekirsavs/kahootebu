const socket = io();
const app = document.getElementById('app');
let state = { role: null, pin: null, name: null, currentQuestion: null, selectedAnswer: null, timer: null };

function iconMark() { return '<span class="brand-mark">B?</span>'; }

function home() {
  state = { role: null, pin: null, name: null, currentQuestion: null, selectedAnswer: null, timer: null };
  app.innerHTML = `
    <div class="app-shell">
      <div class="home">
        <nav class="nav"><div class="brand">${iconMark()}<span>Bilgi Yarışı</span></div><span class="live-pill">Canlı oyun</span></nav>
        <section class="hero">
          <div>
            <div class="eyebrow">Hızlı. Eğlenceli. Birlikte.</div>
            <h1>Her soruda biraz daha heyecan.</h1>
            <p class="hero-copy">Arkadaşlarını, sınıfını veya ekibini kendi oyun odana davet et. Cevapları telefondan ver, skorları büyük ekranda izle.</p>
            <div class="action-row">
              <button class="btn btn-primary" id="hostBtn">Oyun oluştur</button>
              <button class="btn btn-secondary" id="joinBtn">PIN ile katıl</button>
            </div>
          </div>
          <div class="game-preview" aria-hidden="true">
            <div class="preview-card"><div class="eyebrow" style="color:#ffc84a">Soru 3 / 5</div><h2>En büyük okyanus hangisidir?</h2><div class="preview-grid"><span></span><span></span><span></span><span></span></div></div>
          </div>
        </section>
      </div>
    </div>`;
  document.getElementById('hostBtn').onclick = createHost;
  document.getElementById('joinBtn').onclick = joinForm;
}

function joinForm() {
  app.innerHTML = `<div class="modal"><div class="panel"><div class="brand" style="margin-bottom:28px">${iconMark()}<span>Bilgi Yarışı</span></div><h2>Oyuna katıl</h2><div class="field"><label for="pin">OYUN PIN</label><input id="pin" inputmode="numeric" maxlength="6" placeholder="6 haneli PIN" /></div><div class="field"><label for="name">OYUNCU ADI</label><input id="name" maxlength="16" placeholder="Adını yaz" /></div><p class="error" id="error"></p><button class="btn btn-purple full" id="joinSubmit">Katıl</button><button class="btn btn-secondary full" id="back" style="margin-top:8px">Geri</button></div></div>`;
  document.getElementById('joinSubmit').onclick = () => {
    state.role = 'player';
    state.name = document.getElementById('name').value;
    socket.emit('joinRoom', { pin: document.getElementById('pin').value, name: state.name });
  };
  document.getElementById('back').onclick = home;
  document.getElementById('pin').focus();
}

function createHost() {
  state.role = 'host';
  socket.emit('createRoom');
}

function lobby(pin, players) {
  app.innerHTML = `<div class="lobby"><div class="lobby-head"><div class="brand">${iconMark()}<span>Bilgi Yarışı</span></div><button class="btn btn-primary" id="startBtn">Oyunu başlat</button></div><div class="pin-box"><small>Katılım PIN'i</small><strong>${pin}</strong></div><div class="player-list" id="players">${players.map(p => `<span class="player-chip">${escapeHtml(p.name)}</span>`).join('')}</div><div class="waiting"><span id="count">${players.length}</span> oyuncu bekleniyor</div></div>`;
  document.getElementById('startBtn').onclick = () => socket.emit('startGame', { pin });
}

function escapeHtml(value) {
  return String(value).replace(/[&<>'"]/g, char => ({ '&':'&amp;', '<':'&lt;', '>':'&gt;', "'":'&#39;', '"':'&quot;' })[char]);
}

socket.on('roomCreated', ({ pin }) => {
  state.pin = pin;
  lobby(pin, []);
});

socket.on('roomState', data => {
  if (state.role === 'host') {
    const list = document.getElementById('players');
    const count = document.getElementById('count');
    if (list) list.innerHTML = data.players.map(p => `<span class="player-chip">${escapeHtml(p.name)}</span>`).join('');
    if (count) count.textContent = data.players.length;
  }
});

socket.on('joinError', message => {
  const error = document.getElementById('error');
  if (error) error.textContent = message;
});
socket.on('gameError', message => alert(message));

socket.on('joined', ({ pin, name }) => {
  state.pin = pin;
  state.name = name;
  app.innerHTML = `<div class="player-status"><div class="status-card"><div class="brand" style="justify-content:center;margin-bottom:35px">${iconMark()}<span>Bilgi Yarışı</span></div><h1>Hazır mısın?</h1><p class="hero-copy" style="margin:auto">${escapeHtml(name)} olarak katıldın.</p><div class="feedback" id="playerFeedback">PIN ${pin}</div><p>Sunucunun oyunu başlatmasını bekle...</p></div></div>`;
});

socket.on('question', data => {
  clearInterval(state.timer);
  state.selectedAnswer = null;
  state.currentQuestion = data;
  const started = Date.now();
  if (state.role === 'host') {
    app.innerHTML = `<div class="game-host"><div class="question-stage"><div class="host-head"><div class="brand">${iconMark()}<span>${data.index + 1} / ${data.total}</span></div><button class="btn btn-primary" id="nextBtn">Sonuçları göster</button></div><div class="question-title">${escapeHtml(data.text)}</div><div class="answers">${data.answers.map((answer, i) => `<button class="answer" disabled>${String.fromCharCode(65+i)} &nbsp; ${escapeHtml(answer)}</button>`).join('')}</div><div class="stage-footer"><span id="answerCount">0 cevap</span><div class="timer" id="timer">${data.time}</div></div></div></div>`;
    document.getElementById('nextBtn').onclick = () => socket.emit('nextQuestion', { pin: state.pin });
  } else {
    app.innerHTML = `<div class="game-host"><div class="question-stage"><div class="host-head"><div class="brand">${iconMark()}<span>${data.index + 1} / ${data.total}</span></div><div class="timer" id="timer">${data.time}</div></div><div class="question-title">${escapeHtml(data.text)}</div><div class="answers">${data.answers.map((answer, i) => `<button class="answer" data-index="${i}">${String.fromCharCode(65+i)} &nbsp; ${escapeHtml(answer)}</button>`).join('')}</div></div></div>`;
    document.querySelectorAll('.answer').forEach(button => button.onclick = () => {
      if (state.selectedAnswer !== null) return;
      state.selectedAnswer = Number(button.dataset.index);
      document.querySelectorAll('.answer').forEach(btn => btn.disabled = true);
      button.classList.add('selected');
      socket.emit('submitAnswer', { pin: state.pin, answerIndex: state.selectedAnswer, elapsed: (Date.now() - started) / 1000 });
    });
  }
  let remaining = data.time;
  state.timer = setInterval(() => {
    remaining -= 1;
    const timer = document.getElementById('timer');
    if (timer) timer.textContent = Math.max(0, remaining);
    if (remaining <= 0) clearInterval(state.timer);
  }, 1000);
});

socket.on('answerCount', count => {
  const label = document.getElementById('answerCount');
  if (label) label.textContent = `${count} cevap`;
});

socket.on('answerSubmitted', ({ correct }) => {
  app.innerHTML = `<div class="player-status"><div class="status-card"><div class="brand" style="justify-content:center;margin-bottom:30px">${iconMark()}</div><div class="feedback" style="color:${correct?'#34b989':'#f06464'}">${correct?'Doğru!':'Yanlış'}</div><p>Sonuçların gelmesini bekle...</p></div></div>`;
});

socket.on('result', data => {
  clearInterval(state.timer);
  if (state.role === 'host') {
    const max = Math.max(...data.counts, 1);
    app.innerHTML = `<div class="game-host"><div class="host-head"><div class="brand">${iconMark()}<span>Sonuçlar</span></div><button class="btn btn-primary" id="nextBtn">Sıradaki soru</button></div><div class="result-chart">${data.counts.map((count, i) => `<div class="chart-bar" style="height:${Math.max(20,(count/max)*180)}px"><span>${String.fromCharCode(65+i)} · ${count}</span></div>`).join('')}</div><div class="scoreboard">${data.players.map((p,i) => `<div class="score-row"><span class="rank">${i+1}</span><strong>${escapeHtml(p.name)}</strong><span>${p.score} puan</span></div>`).join('')}</div></div>`;
    document.getElementById('nextBtn').onclick = () => socket.emit('nextQuestion', { pin: state.pin });
  } else {
    app.innerHTML = `<div class="player-status"><div class="status-card"><div class="brand" style="justify-content:center;margin-bottom:30px">${iconMark()}</div><h1>Sonuçlar</h1><div class="scoreboard">${data.players.map((p,i) => `<div class="score-row"><span class="rank">${i+1}</span><strong>${escapeHtml(p.name)}</strong><span>${p.score} puan</span></div>`).join('')}</div></div></div>`;
  }
});

socket.on('finished', data => {
  clearInterval(state.timer);
  const winner = data.players[0];
  if (state.role === 'host') {
    app.innerHTML = `<div class="lobby"><div class="lobby-head"><div class="brand">${iconMark()}<span>Bilgi Yarışı</span></div><button class="btn btn-secondary" id="againBtn">Ana ekran</button></div><div class="pin-box"><small>Oyun bitti</small><strong>${winner ? escapeHtml(winner.name) : 'Kazanan yok'}</strong></div><div class="scoreboard">${data.players.map((p,i) => `<div class="score-row"><span class="rank">${i+1}</span><strong>${escapeHtml(p.name)}</strong><span>${p.score} puan</span></div>`).join('')}</div></div>`;
    document.getElementById('againBtn').onclick = home;
  } else {
    const rank = data.players.findIndex(p => p.name === state.name) + 1;
    app.innerHTML = `<div class="player-status"><div class="status-card"><div class="brand" style="justify-content:center;margin-bottom:30px">${iconMark()}</div><h1>${rank === 1 ? 'Birincilik!' : `${rank}. oldun`}</h1><p class="hero-copy" style="margin:auto">Oyun tamamlandı.</p></div></div>`;
  }
});

home();
