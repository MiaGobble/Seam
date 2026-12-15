import type MarkdownIt from 'markdown-it'

// Rendering for API pages. The markdown stays as written; these rules only change the HTML it becomes.
type Token = ReturnType<MarkdownIt['parse']>[number]

const META_HEADERS = ['Type', 'Since', 'Scoped']

function escapeHtml(text: string): string {
  return text.replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;').replace(/"/g, '&quot;')
}

function createHtmlBlock(state: any, html: string): Token {
  const token = new state.Token('html_block', '', 0)
  token.content = html
  return token
}

function getCellText(tokens: Token[], start: number, end: number, tag: string): string[] {
  const cells: string[] = []

  for (let index = start; index < end; index++) {
    if (tokens[index].type === `${tag}_open`) {
      cells.push(tokens[index + 1].content.trim())
    }
  }

  return cells
}

// Turns the Type / Since / Scoped table into one row of labeled facts
function replaceMetaTables(state: any) {
  const tokens: Token[] = state.tokens

  for (let start = 0; start < tokens.length; start++) {
    if (tokens[start].type !== 'table_open') {
      continue
    }

    const end = tokens.findIndex((token, index) => index > start && token.type === 'table_close')
    const headers = getCellText(tokens, start, end, 'th')

    if (headers.join('|') !== META_HEADERS.join('|')) {
      continue
    }

    const values = getCellText(tokens, start, end, 'td')
    const facts = headers
      .map((header, index) => `<div class="api-fact"><span class="api-fact-label">${escapeHtml(header)}</span><span class="api-fact-value">${escapeHtml(values[index] ?? '')}</span></div>`)
      .join('')

    tokens.splice(start, end - start + 1, createHtmlBlock(state, `<div class="api-meta">${facts}</div>\n`))
  }
}

// Splits `Name(Params) -> Return` or `Name : Type` so each part can be colored
function formatSignature(signature: string): string {
  const match = signature.match(/^([\w.]+)(\(.*\))?(.*)$/)

  if (!match) {
    return `<code class="api-signature">${escapeHtml(signature)}</code>`
  }

  const [, name, parameters = '', rest = ''] = match

  return `<code class="api-signature"><span class="api-name">${escapeHtml(name)}</span>`
    + `<span class="api-parameters">${escapeHtml(parameters)}</span>`
    + `<span class="api-returns">${escapeHtml(rest)}</span></code>`
}

// A member heading holds only a signature in backticks. VitePress has already added the permalink after it.
function isMemberHeading(tokens: Token[], index: number): boolean {
  const children = tokens[index + 1]?.children ?? []
  const anchorStart = children.findIndex((child) => child.type === 'link_open')
  const ownChildren = (anchorStart === -1 ? children : children.slice(0, anchorStart)).filter((child) => child.type !== 'text' || child.content.trim() !== '')

  return tokens[index].type === 'heading_open' && tokens[index].tag === 'h4' && ownChildren.length === 1 && ownChildren[0].type === 'code_inline'
}

// Colors each member signature, then wraps each member (a heading run plus its text) in a block
function formatMembers(state: any) {
  const tokens: Token[] = state.tokens
  const result: Token[] = []
  let isMemberOpen = false

  for (let index = 0; index < tokens.length; index++) {
    const token = tokens[index]
    const isHeading = token.type === 'heading_open'

    if (isHeading && isMemberHeading(tokens, index)) {
      const isContinuingRun = result.length > 0 && result[result.length - 1].type === 'heading_close' && result[result.length - 1].tag === 'h4'

      if (!isContinuingRun) {
        if (isMemberOpen) {
          result.push(createHtmlBlock(state, '</div>\n'))
        }

        result.push(createHtmlBlock(state, '<div class="api-member">\n'))
        isMemberOpen = true
      }

      const children = tokens[index + 1].children!
      const codeIndex = children.findIndex((child) => child.type === 'code_inline')
      const html = new state.Token('html_inline', '', 0)
      html.content = formatSignature(children[codeIndex].content)
      children[codeIndex] = html
    } else if (isHeading && isMemberOpen) {
      result.push(createHtmlBlock(state, '</div>\n'))
      isMemberOpen = false
    }

    result.push(token)
  }

  if (isMemberOpen) {
    result.push(createHtmlBlock(state, '</div>\n'))
  }

  state.tokens = result
}

export function apiMarkdown(md: MarkdownIt) {
  md.core.ruler.push('seam_api_pages', (state: any) => {
    if (!state.env?.relativePath?.startsWith('docs/API/')) {
      return
    }

    replaceMetaTables(state)
    formatMembers(state)
  })
}
