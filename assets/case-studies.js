(() => {
  const table = document.querySelector('#merger-case-studies ~ table');
  if (!table) return;

  const body = table.tBodies[0];
  const rows = Array.from(body.rows);
  const headers = Array.from(table.tHead.rows[0].cells);
  const collator = new Intl.Collator('en', { sensitivity: 'base' });

  headers.forEach((header, index) => {
    const label = header.textContent.trim();
    const year = label === 'Year';
    const values = new Map(rows.map(row => {
      const text = row.cells[index].textContent.trim();
      return [row, year ? parseInt(text, 10) : text.replace(/[¹²†]/g, '')];
    }));
    const button = document.createElement('button');
    button.type = 'button';
    button.textContent = label;
    header.scope = 'col';
    header.replaceChildren(button);
    if (year) header.setAttribute('aria-sort', 'descending');

    button.addEventListener('click', () => {
      const ascending = header.getAttribute('aria-sort') !== 'ascending';
      headers.forEach(cell => cell.removeAttribute('aria-sort'));
      header.setAttribute('aria-sort', ascending ? 'ascending' : 'descending');
      const sorted = rows.slice().sort((a, b) => {
        const x = values.get(a);
        const y = values.get(b);
        // Keep hypothetical deals below dated decisions in either year order.
        if (year && (Number.isNaN(x) || Number.isNaN(y))) {
          return Number.isNaN(x) - Number.isNaN(y);
        }
        const order = year ? x - y : collator.compare(x, y);
        return ascending ? order : -order;
      });
      body.append(...sorted);
    });
  });
})();
