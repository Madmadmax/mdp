import Foundation

enum HTMLTemplate {
    /// marked.min.js bundled in Resources (offline GitHub-flavored markdown).
    private static let markedJS: String = {
        guard let u = Bundle.main.url(forResource: "marked.min", withExtension: "js"),
              let s = try? String(contentsOf: u, encoding: .utf8) else { return "" }
        return s
    }()

    /// JSON-encode the markdown source so it can be embedded as a JS string
    /// literal without any escaping/injection hazard.
    private static func jsString(_ s: String) -> String {
        guard let data = try? JSONSerialization.data(withJSONObject: s, options: [.fragmentsAllowed]),
              let json = String(data: data, encoding: .utf8) else { return "\"\"" }
        // HTML parsing sees closing script tags before JavaScript string parsing.
        return json.replacingOccurrences(of: "<", with: "\\u003c")
    }

    static func render(markdown: String) -> String {
        let nonce = UUID().uuidString
        return """
        <!doctype html>
        <html>
        <head>
        <meta charset="utf-8">
        <meta http-equiv="Content-Security-Policy" content="default-src 'none'; script-src 'nonce-\(nonce)'; style-src 'unsafe-inline'; img-src file: data: https: http:; base-uri 'none'; form-action 'none'">
        <meta name="viewport" content="width=device-width, initial-scale=1">
        <style>\(css)</style>
        <script nonce="\(nonce)">\(markedJS)</script>
        </head>
        <body>
        <article id="content"></article>
        <script nonce="\(nonce)">
        marked.setOptions({ gfm: true, breaks: false });
        document.getElementById('content').innerHTML = marked.parse(\(jsString(markdown)));
        \(copyScript)
        \(SearchScript.source)
        </script>
        </body>
        </html>
        """
    }

    static let copyMessageName = "mdpCopy"

    /// Icons instead of a text label keep the button invisible to in-page search.
    private static let copyScript = """
    (() => {
      const icon = '<svg viewBox="0 0 16 16" width="14" height="14" fill="none" stroke="currentColor" stroke-width="1.4" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">';
      const copyIcon = icon + '<rect x="5.5" y="5.5" width="8" height="8" rx="1.5"/><path d="M10.5 5.5V4A1.5 1.5 0 0 0 9 2.5H4A1.5 1.5 0 0 0 2.5 4v5A1.5 1.5 0 0 0 4 10.5h1.5"/></svg>';
      const doneIcon = icon + '<path d="M3 8.5l3 3 7-7"/></svg>';
      for (const pre of document.querySelectorAll('#content pre')) {
        const block = document.createElement('div');
        block.className = 'code-block';
        pre.replaceWith(block);
        const button = document.createElement('button');
        button.type = 'button';
        button.className = 'copy-button';
        button.title = 'Copy';
        button.setAttribute('aria-label', 'Copy code');
        button.innerHTML = copyIcon;
        let timer = 0;
        button.addEventListener('click', () => {
          const code = pre.querySelector('code') ?? pre;
          window.webkit?.messageHandlers?.\(copyMessageName)?.postMessage(code.textContent.replace(/\\n$/, ''));
          button.innerHTML = doneIcon;
          button.classList.add('copied');
          clearTimeout(timer);
          timer = setTimeout(() => {
            button.innerHTML = copyIcon;
            button.classList.remove('copied');
          }, 1500);
        });
        block.append(pre, button);
      }
    })();
    """

    private static let css = """
    :root {
      --bg: #1c1c1f;
      --fg: #d6d6d9;
      --muted: #8a8a93;
      --accent: #7aa2f7;
      --border: #2e2e33;
      --code-bg: #252529;
    }
    * { box-sizing: border-box; }
    html, body { background: transparent; margin: 0; }
    body {
      color: var(--fg);
      font: 16px/1.7 -apple-system, "SF Pro Text", system-ui, sans-serif;
      -webkit-font-smoothing: antialiased;
      padding: 56px 44px 80px;
    }
    #content { max-width: 760px; margin: 0 auto; }
    h1, h2, h3, h4, h5, h6 {
      font-weight: 600; line-height: 1.3;
      margin: 1.6em 0 0.6em; color: #fff;
    }
    h1 { font-size: 1.9em; margin-top: 0; }
    h2 { font-size: 1.5em; padding-bottom: .3em; border-bottom: 1px solid var(--border); }
    h3 { font-size: 1.25em; }
    h4 { font-size: 1.05em; }
    p, ul, ol, blockquote, table, pre { margin: 0 0 1em; }
    a { color: var(--accent); text-decoration: none; }
    a:hover { text-decoration: underline; }
    strong { color: #fff; font-weight: 600; }
    ul, ol { padding-left: 1.6em; }
    li { margin: .25em 0; }
    blockquote {
      margin-left: 0; padding: .2em 1em;
      border-left: 3px solid var(--border); color: var(--muted);
    }
    code {
      font: 0.88em "SF Mono", ui-monospace, "JetBrains Mono", Menlo, monospace;
      background: var(--code-bg); padding: .15em .4em; border-radius: 5px;
    }
    pre {
      background: var(--code-bg); padding: 14px 16px;
      border-radius: 10px; overflow-x: auto; border: 1px solid var(--border);
    }
    pre code { background: none; padding: 0; }
    .code-block { position: relative; margin: 0 0 1em; }
    .code-block > pre { margin: 0; }
    .copy-button {
      position: absolute; top: 8px; right: 8px;
      display: flex; align-items: center; justify-content: center;
      width: 28px; height: 28px; padding: 0;
      color: var(--muted); background: var(--code-bg);
      border: 1px solid var(--border); border-radius: 6px;
      cursor: pointer; opacity: 0; transition: opacity .15s, color .15s;
    }
    .code-block:hover .copy-button, .copy-button:focus-visible, .copy-button.copied { opacity: 1; }
    .copy-button:hover { color: var(--fg); }
    .copy-button.copied { color: #9ece6a; }
    hr { border: none; border-top: 1px solid var(--border); margin: 2em 0; }
    img { max-width: 100%; border-radius: 8px; }
    table { border-collapse: collapse; width: 100%; }
    th, td { border: 1px solid var(--border); padding: .5em .8em; text-align: left; }
    th { background: var(--code-bg); }
    table tr:nth-child(2n) { background: rgba(255,255,255,.02); }
    input[type="checkbox"] { margin-right: .4em; }
    ::selection { background: rgba(122,162,247,.35); }
    ::-webkit-scrollbar { width: 9px; height: 9px; }
    ::-webkit-scrollbar-thumb { background: #3a3a40; border-radius: 5px; }
    ::-webkit-scrollbar-thumb:hover { background: #4a4a52; }
    """
}
