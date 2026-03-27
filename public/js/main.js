// Auto-dismiss flash messages after 4 seconds
document.addEventListener('DOMContentLoaded', () => {
  const flashes = document.querySelectorAll('.flash');
  flashes.forEach(f => {
    setTimeout(() => {
      f.style.transition = 'opacity 0.5s ease';
      f.style.opacity = '0';
      setTimeout(() => f.remove(), 500);
    }, 4000);
  });

  // Animate stat values counting up
  document.querySelectorAll('.stat-value').forEach(el => {
    const text = el.textContent.trim();
    const num = parseFloat(text.replace(/[^0-9.]/g, ''));
    if (!isNaN(num) && num > 0 && num < 100000) {
      const prefix = text.match(/^[^0-9]*/)?.[0] || '';
      const suffix = text.match(/[^0-9.]*$/)?.[0] || '';
      const isFloat = text.includes('.');
      let start = 0;
      const duration = 800;
      const step = num / (duration / 16);
      const counter = setInterval(() => {
        start = Math.min(start + step, num);
        el.textContent = prefix + (isFloat ? start.toFixed(2) : Math.floor(start).toLocaleString('en-IN')) + suffix;
        if (start >= num) clearInterval(counter);
      }, 16);
    }
  });
});
