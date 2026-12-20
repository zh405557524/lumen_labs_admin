const audio = document.querySelector('audio');
const slider = document.querySelector('input');
const clock = document.querySelector('time');
const message = document.querySelector('[role=alert]');
const canvas = document.querySelector('canvas');
const context = canvas.getContext('2d');
const toggle = document.querySelector('#toggle');
const listen = document.querySelector('#listen span');

function updateProgress() {
  slider.value = audio.currentTime;
  clock.textContent = '00:' + String(Math.floor(audio.currentTime)).padStart(2, '0');
  context.clearRect(0, 0, canvas.width, canvas.height);
  for (let x = 0; x < canvas.width; x += 12) {
    const height = 12 + 66 * Math.abs(Math.sin(x * .027) * Math.cos(x * .168));
    context.fillStyle = x / canvas.width <= slider.value / slider.max ? '#ed503e' : '#cabbb2';
    context.fillRect(x, (canvas.height - height) / 2, 6, height);
  }
}

function updateButtons() {
  document.body.classList.toggle('playing', !audio.paused);
  toggle.setAttribute('aria-label', audio.paused ? '播放橘色海岸' : '暂停橘色海岸');
  listen.textContent = audio.paused ? '试听旋律' : '暂停试听';
}

async function playOrPause() {
  message.textContent = '';
  if (!audio.paused) {
    audio.pause();
    return;
  }
  try {
    if (audio.error) audio.load();
    await audio.play();
  } catch (error) {
    if (error.name !== 'AbortError') message.textContent = '暂时无法播放，请稍后重试。';
  }
}

document.querySelectorAll('button').forEach(button => button.onclick = playOrPause);
audio.onplay = audio.onpause = updateButtons;
audio.ontimeupdate = updateProgress;
audio.onloadedmetadata = () => { slider.max = audio.duration; };
audio.onerror = () => { message.textContent = '音频加载失败，请重试。'; };
slider.oninput = () => { audio.currentTime = Number(slider.value); };
updateProgress();
