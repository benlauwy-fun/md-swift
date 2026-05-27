import Foundation

enum HTMLTemplate {
    static let css = """
    :root {
      --bg: #ffffff;
      --fg: #1a1a1a;
      --fg-secondary: #555555;
      --border: #e0e0e0;
      --code-bg: #f5f5f5;
      --blockquote-border: #d0d0d0;
      --link: #0366d6;
      --hr: #e0e0e0;
      --table-border: #ddd;
      --table-stripe: #f9f9f9;
    }

    [data-theme="dark"] {
      --bg: #1e1e1e;
      --fg: #d4d4d4;
      --fg-secondary: #999999;
      --border: #333333;
      --code-bg: #2d2d2d;
      --blockquote-border: #444444;
      --link: #58a6ff;
      --hr: #333333;
      --table-border: #444;
      --table-stripe: #262626;
    }

    * {
      margin: 0;
      padding: 0;
      box-sizing: border-box;
    }

    body {
      font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Helvetica, Arial, sans-serif;
      font-size: 16px;
      line-height: 1.6;
      color: var(--fg);
      background-color: var(--bg);
      padding: 2rem;
      max-width: 100%;
      overflow-x: hidden;
      -webkit-font-smoothing: antialiased;
    }

    #welcome {
      display: flex;
      align-items: center;
      justify-content: center;
      height: 60vh;
      color: var(--fg-secondary);
      font-size: 1.1rem;
      text-align: center;
    }

    #welcome kbd {
      display: inline-block;
      padding: 2px 6px;
      font-family: SFMono-Regular, Consolas, "Liberation Mono", Menlo, monospace;
      font-size: 0.85em;
      border: 1px solid var(--border);
      border-radius: 4px;
      background: var(--code-bg);
    }

    #content {
      max-width: 48rem;
      margin: 0 auto;
      word-wrap: break-word;
      overflow-wrap: break-word;
    }

    /* Headings */
    #content h1, #content h2, #content h3,
    #content h4, #content h5, #content h6 {
      margin-top: 1.5em;
      margin-bottom: 0.5em;
      font-weight: 600;
      line-height: 1.3;
    }

    #content h1 { font-size: 2em; border-bottom: 1px solid var(--border); padding-bottom: 0.3em; }
    #content h2 { font-size: 1.5em; border-bottom: 1px solid var(--border); padding-bottom: 0.3em; }

    #content hr + h1, #content hr + h2 { border-bottom: none; margin-top: 0.5em; }
    #content h1 + h2 { border-bottom: none; margin-top: 0.3em; }
    #content h3 { font-size: 1.25em; }
    #content h4 { font-size: 1em; }
    #content h5 { font-size: 0.875em; }
    #content h6 { font-size: 0.85em; color: var(--fg-secondary); }

    /* Paragraphs & inline */
    #content p {
      margin-bottom: 1em;
    }

    #content strong { font-weight: 600; }
    #content em { font-style: italic; }

    #content a {
      color: var(--link);
      text-decoration: none;
    }
    #content a:hover {
      text-decoration: underline;
    }

    /* Lists */
    #content ul, #content ol {
      margin-bottom: 1em;
      padding-left: 2em;
    }
    #content li {
      margin-bottom: 0.25em;
    }
    #content li > ul, #content li > ol {
      margin-bottom: 0;
    }

    /* Code */
    #content code {
      font-family: SFMono-Regular, Consolas, "Liberation Mono", Menlo, monospace;
      font-size: 0.875em;
      background-color: var(--code-bg);
      padding: 0.2em 0.4em;
      border-radius: 4px;
    }

    #content pre {
      background-color: var(--code-bg);
      padding: 1em;
      border-radius: 6px;
      overflow-x: auto;
      margin-bottom: 1em;
    }

    #content pre code {
      background: none;
      padding: 0;
      font-size: 0.875em;
      line-height: 1.5;
    }

    /* Blockquotes */
    #content blockquote {
      border-left: 4px solid var(--blockquote-border);
      padding: 0.5em 1em;
      margin-bottom: 1em;
      color: var(--fg-secondary);
    }
    #content blockquote p:last-child {
      margin-bottom: 0;
    }

    /* Horizontal rules */
    #content hr {
      border: none;
      border-top: 2px solid var(--hr);
      margin: 2em 0;
    }

    /* Images */
    #content img {
      max-width: 100%;
      height: auto;
      border-radius: 4px;
      margin: 0.5em 0;
    }

    /* Tables */
    #content table {
      width: 100%;
      border-collapse: collapse;
      margin-bottom: 1em;
      overflow-x: auto;
      display: block;
    }
    #content th, #content td {
      border: 1px solid var(--table-border);
      padding: 0.5em 0.75em;
      text-align: left;
    }
    #content th {
      font-weight: 600;
      background-color: var(--code-bg);
    }
    #content tr:nth-child(even) {
      background-color: var(--table-stripe);
    }

    /* Task lists */
    #content input[type="checkbox"] {
      margin-right: 0.5em;
      vertical-align: middle;
    }
    #content li > input[type="checkbox"] + p {
      display: inline;
    }

    /* Find bar */
    .find-bar {
      position: fixed;
      top: 0;
      right: 0;
      display: flex;
      align-items: center;
      gap: 4px;
      padding: 6px 10px;
      background: var(--bg);
      border: 1px solid var(--border);
      border-top: none;
      border-radius: 0 0 0 8px;
      box-shadow: 0 2px 8px rgba(0, 0, 0, 0.15);
      z-index: 1000;
    }

    .find-bar.hidden {
      display: none;
    }

    .find-bar input[type="text"] {
      width: 200px;
      padding: 4px 8px;
      font-size: 13px;
      font-family: inherit;
      color: var(--fg);
      background: var(--code-bg);
      border: 1px solid var(--border);
      border-radius: 4px;
      outline: none;
      line-height: 20px;
    }

    .find-bar input[type="text"]:focus {
      border-color: var(--link);
    }

    .find-bar input[type="text"]::placeholder {
      color: var(--fg-secondary);
    }

    .find-matches {
      font-size: 12px;
      color: var(--fg-secondary);
      min-width: 60px;
      text-align: center;
      white-space: nowrap;
    }

    .find-btn {
      background: none;
      border: 1px solid transparent;
      border-radius: 4px;
      color: var(--fg-secondary);
      font-size: 14px;
      width: 26px;
      height: 26px;
      display: flex;
      align-items: center;
      justify-content: center;
      cursor: pointer;
    }

    .find-btn:hover {
      background: var(--code-bg);
      border-color: var(--border);
      color: var(--fg);
    }

    .find-close {
      font-size: 18px;
    }

    /* Find highlights */
    mark.find-match {
      background-color: #fc0;
      color: #000;
      padding: 0;
      border-radius: 2px;
    }

    mark.find-match-active {
      background-color: #f70;
      color: #fff;
      padding: 0;
      border-radius: 2px;
    }

    /* Link tooltip */
    .link-tooltip {
      position: fixed;
      bottom: 8px;
      left: 8px;
      max-width: 80%;
      padding: 4px 8px;
      font-size: 12px;
      font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Helvetica, Arial, sans-serif;
      color: var(--fg-secondary);
      background: var(--code-bg);
      border: 1px solid var(--border);
      border-radius: 4px;
      white-space: nowrap;
      overflow: hidden;
      text-overflow: ellipsis;
      pointer-events: none;
      opacity: 0;
      transition: opacity 0.15s ease;
      z-index: 999;
    }
    .link-tooltip.visible {
      opacity: 1;
    }

    /* Print / PDF export */
    @media print {
      :root, [data-theme="dark"] {
        --bg: #ffffff;
        --fg: #1a1a1a;
        --fg-secondary: #555555;
        --border: #e0e0e0;
        --code-bg: #f5f5f5;
        --blockquote-border: #d0d0d0;
        --link: #0366d6;
        --hr: #e0e0e0;
        --table-border: #ddd;
        --table-stripe: #f9f9f9;
      }

      body {
        padding: 0;
        margin: 0;
        background-color: white;
        color: black;
      }

      #content {
        max-width: 100%;
      }

      #content h1, #content h2, #content h3,
      #content h4, #content h5, #content h6 {
        page-break-after: avoid;
        break-after: avoid;
      }

      #content p, #content li {
        orphans: 3;
        widows: 3;
      }

      #content pre, #content blockquote,
      #content table, #content img {
        page-break-inside: avoid;
        break-inside: avoid;
      }

      .find-bar, .link-tooltip, #welcome {
        display: none !important;
      }
    }
    """

    static let javascript = """
    // --- Theme ---
    function setTheme(theme) {
      document.documentElement.setAttribute('data-theme', theme);
    }

    // --- Content loading ---
    function loadContent(html) {
      document.getElementById('welcome').style.display = 'none';
      document.getElementById('content').innerHTML = html;
      window.scrollTo(0, 0);
      clearFind();
    }

    function updateContent(html) {
      document.getElementById('content').innerHTML = html;
      clearFind();
    }

    // --- Find bar ---
    const findBar = document.getElementById('find-bar');
    const findInput = document.getElementById('find-input');
    const findMatches = document.getElementById('find-matches');
    const findPrevBtn = document.getElementById('find-prev');
    const findNextBtn = document.getElementById('find-next');
    const findCloseBtn = document.getElementById('find-close');

    let matches = [];
    let currentIndex = -1;

    function removeHighlights() {
      const marks = document.querySelectorAll('mark.find-match, mark.find-match-active');
      marks.forEach(function(mark) {
        const parent = mark.parentNode;
        while (mark.firstChild) {
          parent.insertBefore(mark.firstChild, mark);
        }
        parent.removeChild(mark);
        parent.normalize();
      });
      matches = [];
      currentIndex = -1;
    }

    function searchContent(text) {
      removeHighlights();
      if (!text) return;

      const contentEl = document.getElementById('content');
      const searchLower = text.toLowerCase();
      const walker = document.createTreeWalker(contentEl, NodeFilter.SHOW_TEXT);

      const allMatches = [];
      let node;
      while ((node = walker.nextNode())) {
        const nodeLower = node.textContent.toLowerCase();
        let idx = 0;
        while ((idx = nodeLower.indexOf(searchLower, idx)) !== -1) {
          allMatches.push({ node: node, offset: idx, length: text.length });
          idx += text.length;
        }
      }

      for (let i = allMatches.length - 1; i >= 0; i--) {
        const m = allMatches[i];
        const range = document.createRange();
        range.setStart(m.node, m.offset);
        range.setEnd(m.node, m.offset + m.length);
        const mark = document.createElement('mark');
        mark.className = 'find-match';
        range.surroundContents(mark);
        matches.unshift(mark);
      }
    }

    function setActiveMatch(index) {
      const prev = document.querySelector('mark.find-match-active');
      if (prev) {
        prev.className = 'find-match';
      }
      if (index >= 0 && index < matches.length) {
        matches[index].className = 'find-match-active';
      }
    }

    function scrollToMatch() {
      if (currentIndex < 0 || currentIndex >= matches.length) return;
      const mark = matches[currentIndex];
      const rect = mark.getBoundingClientRect();
      const pad = findBar.offsetHeight + 20;
      if (rect.top < pad || rect.bottom > window.innerHeight) {
        window.scrollTo({ top: window.scrollY + rect.top - pad - 40, behavior: 'smooth' });
      }
    }

    function updateMatchDisplay() {
      if (matches.length > 0) {
        findMatches.textContent = (currentIndex + 1) + ' of ' + matches.length;
      } else {
        findMatches.textContent = findInput.value ? 'No results' : '';
      }
    }

    function clearFind() {
      removeHighlights();
      if (!findBar.classList.contains('hidden') && findInput.value) {
        searchContent(findInput.value);
        if (matches.length > 0) currentIndex = 0;
        setActiveMatch(currentIndex);
        updateMatchDisplay();
      }
    }

    function showFindBar() {
      findBar.classList.remove('hidden');
      findInput.focus();
      findInput.select();
    }

    function hideFindBar() {
      findBar.classList.add('hidden');
      findMatches.textContent = '';
      findInput.value = '';
      removeHighlights();
    }

    function toggleFindBar() {
      if (findBar.classList.contains('hidden')) {
        showFindBar();
      } else {
        hideFindBar();
      }
    }

    function doFind(forward) {
      if (!findInput.value || matches.length === 0) return;
      if (forward) {
        currentIndex = (currentIndex + 1) % matches.length;
      } else {
        currentIndex = (currentIndex - 1 + matches.length) % matches.length;
      }
      setActiveMatch(currentIndex);
      scrollToMatch();
      updateMatchDisplay();
    }

    findInput.addEventListener('input', function() {
      const text = findInput.value;
      if (text) {
        searchContent(text);
        if (matches.length > 0) currentIndex = 0;
        setActiveMatch(currentIndex);
        scrollToMatch();
      } else {
        removeHighlights();
      }
      updateMatchDisplay();
    });

    findInput.addEventListener('keydown', function(e) {
      if (e.key === 'Enter') {
        e.preventDefault();
        doFind(!e.shiftKey);
      } else if (e.key === 'Escape') {
        hideFindBar();
      }
    });

    findNextBtn.addEventListener('click', function() {
      doFind(true);
      findInput.focus();
    });
    findPrevBtn.addEventListener('click', function() {
      doFind(false);
      findInput.focus();
    });
    findCloseBtn.addEventListener('click', function() { hideFindBar(); });

    // --- Link tooltip ---
    const linkTooltip = document.getElementById('link-tooltip');
    let linkHoverTimer = null;

    document.addEventListener('mouseover', function(e) {
      const anchor = e.target.closest('#content a');
      if (!anchor) return;
      const href = anchor.getAttribute('href');
      if (!href) return;
      linkHoverTimer = setTimeout(function() {
        linkTooltip.textContent = href;
        linkTooltip.classList.add('visible');
      }, 500);
    });

    document.addEventListener('mouseout', function(e) {
      const anchor = e.target.closest('#content a');
      if (!anchor) return;
      clearTimeout(linkHoverTimer);
      linkHoverTimer = null;
      linkTooltip.classList.remove('visible');
    });
    """

    static let fullHTML = """
    <!DOCTYPE html>
    <html lang="en">
    <head>
      <meta charset="UTF-8">
      <meta name="viewport" content="width=device-width, initial-scale=1.0">
      <title>MD View</title>
      <style>\(css)</style>
    </head>
    <body>
      <div id="find-bar" class="find-bar hidden">
        <input id="find-input" type="text" placeholder="Find..." aria-label="Find in page">
        <span id="find-matches" class="find-matches"></span>
        <button id="find-prev" class="find-btn" title="Previous match (Shift+Enter)">&#x25B2;</button>
        <button id="find-next" class="find-btn" title="Next match (Enter)">&#x25BC;</button>
        <button id="find-close" class="find-btn find-close" title="Close (Escape)">&times;</button>
      </div>
      <div id="welcome">
        <p>Use <strong>File &rarr; Open</strong> or <kbd>\u{2318}O</kbd> to open a Markdown file.</p>
      </div>
      <article id="content"></article>
      <div id="link-tooltip" class="link-tooltip"></div>
      <script>\(javascript)</script>
    </body>
    </html>
    """
}
