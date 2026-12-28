const express = require('express');
const http = require('http');
const { Server } = require('socket.io');

const app = express();
const server = http.createServer(app);
const io = new Server(server);

app.use(express.static('public'));
app.get('/health', (_req, res) => res.status(200).json({ status: 'ok' }));

const questions = [
  { text: 'Türkiye\'nin başkenti neresidir?', answers: ['İstanbul', 'Ankara', 'İzmir', 'Bursa'], correct: 1, time: 20 },
  { text: 'Dünyanın en büyük okyanusu hangisidir?', answers: ['Atlantik', 'Hint', 'Pasifik', 'Arktik'], correct: 2, time: 20 },
  { text: '2 + 2 × 2 işleminin sonucu kaçtır?', answers: ['8', '6', '4', '10'], correct: 1, time: 15 },
  { text: 'Hangi gezegen Kızıl Gezegen olarak bilinir?', answers: ['Venüs', 'Jüpiter', 'Mars', 'Satürn'], correct: 2, time: 15 },
  { text: 'HTML açılımı nedir?', answers: ['HyperText Markup Language', 'HighText Machine Language', 'Hyper Tool Multi Language', 'Home Text Markup Language'], correct: 0, time: 20 }
];

const rooms = new Map();

function makePin() {
  let pin;
  do pin = String(Math.floor(100000 + Math.random() * 900000));
  while (rooms.has(pin));
  return pin;
}

function publicState(room) {
  return {
    pin: room.pin,
    status: room.status,
    players: [...room.players.values()].map(({ name, score, streak }) => ({ name, score, streak }))
      .sort((a, b) => b.score - a.score),
    questionIndex: room.questionIndex,
    questionCount: questions.length
  };
}

io.on('connection', socket => {
  socket.on('createRoom', () => {
    const pin = makePin();
    const room = { pin, hostId: socket.id, status: 'lobby', players: new Map(), questionIndex: -1, answers: new Map(), questionTimer: null };
    rooms.set(pin, room);
    socket.join(pin);
    socket.emit('roomCreated', { pin });
  });

  socket.on('joinRoom', ({ pin, name }) => {
    const room = rooms.get(String(pin));
    const cleanName = String(name || '').trim().slice(0, 16);
    if (!room) return socket.emit('joinError', 'Oyun bulunamadı');
    if (room.status !== 'lobby') return socket.emit('joinError', 'Bu oyun zaten başladı');
    if (!cleanName) return socket.emit('joinError', 'Bir isim yaz');
    if ([...room.players.values()].some(player => player.name.toLowerCase() === cleanName.toLowerCase())) {
      return socket.emit('joinError', 'Bu isim zaten alınmış');
    }

    room.players.set(socket.id, { name: cleanName, score: 0, streak: 0 });
    socket.join(pin);
    socket.data.pin = pin;
    socket.data.role = 'player';
    socket.emit('joined', { pin, name: cleanName });
    io.to(pin).emit('roomState', publicState(room));
  });

  socket.on('startGame', ({ pin }) => {
    const room = rooms.get(String(pin));
    if (!room || room.hostId !== socket.id) return;
    if (room.players.size === 0) return io.to(socket.id).emit('gameError', 'Önce en az bir oyuncu bekleyin');
    room.status = 'question';
    room.questionIndex = 0;
    room.answers.clear();
    sendQuestion(room);
  });

  socket.on('nextQuestion', ({ pin }) => {
    const room = rooms.get(String(pin));
    if (!room || room.hostId !== socket.id) return;
    if (room.status === 'finished') return;

    if (room.status === 'question') {
      room.status = 'result';
      sendResult(room);
    } else if (room.status === 'result') {
      if (room.questionIndex >= questions.length - 1) {
        room.status = 'finished';
        clearTimeout(room.questionTimer);
        io.to(pin).emit('finished', publicState(room));
      } else {
        room.questionIndex += 1;
        room.status = 'question';
        room.answers.clear();
        sendQuestion(room);
      }
    }
  });

  socket.on('submitAnswer', ({ pin, answerIndex, elapsed }) => {
    const room = rooms.get(String(pin));
    if (!room || room.status !== 'question') return;
    const player = room.players.get(socket.id);
    if (!player || room.answers.has(socket.id)) return;

    const question = questions[room.questionIndex];
    const correct = answerIndex === question.correct;
    if (correct) {
      player.streak += 1;
      const speedBonus = Math.max(0, 500 - Math.round(elapsed * 18));
      player.score += 500 + speedBonus + Math.min(player.streak - 1, 5) * 100;
    } else {
      player.streak = 0;
    }

    room.answers.set(socket.id, { answerIndex, correct, elapsed });
    io.to(room.hostId).emit('answerCount', room.answers.size);
    socket.emit('answerSubmitted', { correct });
  });

  socket.on('disconnect', () => {
    const pin = socket.data.pin;
    if (!pin) return;
    const room = rooms.get(pin);
    if (!room) return;
    if (room.players.has(socket.id)) {
      room.players.delete(socket.id);
      io.to(pin).emit('roomState', publicState(room));
    }
  });
});

function sendQuestion(room) {
  const question = questions[room.questionIndex];
  clearTimeout(room.questionTimer);
  io.to(room.pin).emit('question', {
    index: room.questionIndex,
    total: questions.length,
    text: question.text,
    answers: question.answers,
    time: question.time
  });
  room.questionTimer = setTimeout(() => {
    if (room.status === 'question') {
      room.status = 'result';
      sendResult(room);
    }
  }, question.time * 1000);
}

function sendResult(room) {
  const question = questions[room.questionIndex];
  const counts = question.answers.map((_, index) =>
    [...room.answers.values()].filter(answer => answer.answerIndex === index).length
  );
  io.to(room.pin).emit('result', {
    correctIndex: question.correct,
    counts,
    players: [...room.players.values()].sort((a, b) => b.score - a.score)
  });
}

const PORT = process.env.PORT || 3000;
server.listen(PORT, '0.0.0.0', () => {
  console.log(`Quiz uygulaması hazır: http://localhost:${PORT}`);
});
