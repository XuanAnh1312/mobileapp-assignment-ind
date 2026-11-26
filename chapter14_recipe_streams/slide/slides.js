const slides = Array.from(document.querySelectorAll('.slide'));
const viewport = document.querySelector('.viewport');
const frame = document.querySelector('.frame');
const page = document.getElementById('page');
const previous = document.getElementById('previous');
const next = document.getElementById('next');
const notesButton = document.getElementById('notes');
const notes = document.getElementById('speaker-notes');
const noteContent = document.getElementById('note-content');
const fullscreen = document.getElementById('fullscreen');
const outline = document.getElementById('outline');
const outlineList = document.getElementById('outline-list');
let current = 0;

const outlineButtons = slides.map((slide, index) => {
  const item = document.createElement('li');
  const button = document.createElement('button');
  const heading = slide.querySelector('h1, h2');
  button.type = 'button';
  button.textContent = heading.innerText.replace(/\s+/g, ' ').trim();
  button.addEventListener('click', () => {
    outline.close();
    show(index);
  });
  item.append(button);
  outlineList.append(item);
  return button;
});

function fit() {
  const spacing = viewport.clientWidth > 720 ? 28 : 8;
  const scale = Math.min(
    (viewport.clientWidth - spacing) / 1280,
    (viewport.clientHeight - spacing) / 720,
  );
  frame.style.setProperty('--scale', Math.max(0.05, scale));
}

function show(index) {
  current = Math.max(0, Math.min(slides.length - 1, index));
  slides.forEach((slide, number) => {
    slide.hidden = number !== current;
    if (number === current) outlineButtons[number].setAttribute('aria-current', 'true');
    else outlineButtons[number].removeAttribute('aria-current');
  });
  noteContent.replaceChildren(slides[current].querySelector('.notes').content.cloneNode(true));
  notes.scrollTop = 0;
  page.textContent = (current + 1) + ' / ' + slides.length;
  previous.disabled = current === 0;
  next.disabled = current === slides.length - 1;
  const hash = '#' + (current + 1);
  if (location.hash !== hash) history.replaceState(null, '', hash);
}

function readSlide() {
  const number = Number(location.hash.slice(1));
  show(Number.isInteger(number) && number > 0 ? number - 1 : 0);
}

function toggleNotes() {
  notes.hidden = !notes.hidden;
  notesButton.setAttribute('aria-pressed', String(!notes.hidden));
}

function toggleOutline() {
  if (outline.open) {
    outline.close();
  } else {
    outline.showModal();
    outlineButtons[current].focus();
  }
}

async function toggleFullscreen() {
  if (document.fullscreenElement) await document.exitFullscreen();
  else if (document.fullscreenEnabled) await document.documentElement.requestFullscreen();
}

previous.addEventListener('click', () => show(current - 1));
next.addEventListener('click', () => show(current + 1));
notesButton.addEventListener('click', toggleNotes);
fullscreen.hidden = !document.fullscreenEnabled;
fullscreen.addEventListener('click', toggleFullscreen);
document.getElementById('overview').addEventListener('click', toggleOutline);
document.getElementById('close-outline').addEventListener('click', () => outline.close());
document.getElementById('print').addEventListener('click', () => window.print());
document.addEventListener('fullscreenchange', () => {
  fullscreen.textContent = document.fullscreenElement ? 'Thoát toàn màn hình' : 'Toàn màn hình';
});

document.addEventListener('keydown', (event) => {
  if (event.altKey || event.ctrlKey || event.metaKey) return;
  if (outline.open && event.key.toLowerCase() !== 'o') return;
  switch (event.key.toLowerCase()) {
    case ' ':
      if (event.target.closest('button, a')) return;
      show(current + 1);
      break;
    case 'arrowright':
    case 'arrowdown':
    case 'pagedown':
      show(current + 1);
      break;
    case 'arrowleft':
    case 'arrowup':
    case 'pageup':
      show(current - 1);
      break;
    case 'home':
      show(0);
      break;
    case 'end':
      show(slides.length - 1);
      break;
    case 'n':
      toggleNotes();
      break;
    case 'o':
      toggleOutline();
      break;
    case 'f':
      toggleFullscreen();
      break;
    default:
      return;
  }
  event.preventDefault();
});

window.addEventListener('hashchange', readSlide);
new ResizeObserver(fit).observe(viewport);
readSlide();
fit();
