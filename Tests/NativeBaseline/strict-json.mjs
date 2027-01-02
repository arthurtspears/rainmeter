// JSON.parse validates the JSON grammar and constructs values, but silently
// keeps the final value of a repeated property. First scan the original
// text, decoding each property name, with a separate set per object.
// Callers bound the input (1 MiB offline; 2048 characters per live marker).
export class DuplicateJsonProperty extends SyntaxError {
    constructor(actualPosition, prefixEnd) {
        super('Duplicate JSON property.');
        this.actualPosition = actualPosition;
        this.prefixEnd = prefixEnd;
    }
}

const whitespace = ch => ch === ' ' || ch === '\t' || ch === '\r' || ch === '\n';

export function parseUniqueJson(text) {
    const frames = [];
    let actualPosition = null;
    let prefixEnd = null;
    for (let i = 0; i < text.length; ++i) {
        const ch = text[i];
        if (ch === '"') {
            const start = i++;
            // Consume the complete string, including escaped delimiters.
            // JSON.parse below remains responsible for escape validity.
            while (i < text.length && text[i] !== '"') {
                if (text[i] === '\\') ++i;
                ++i;
            }
            if (i >= text.length) throw new SyntaxError('Unterminated JSON string.');
            const frame = frames.at(-1);
            if (frame?.keys) {
                let next = i + 1;
                while (whitespace(text[next])) ++next;
                if (text[next] === ':') {
                    const name = JSON.parse(text.slice(start, i + 1));
                    if (frame.keys.has(name))
                        throw new DuplicateJsonProperty(actualPosition, prefixEnd);
                    frame.keys.add(name);
                }
            }
        } else if (ch === '{') {
            frames.push({ end: '}', keys: new Set() });
        } else if (ch === '[') {
            if (frames.length === 0) {
                actualPosition = 1;
                prefixEnd = null;
            }
            frames.push({ end: ']' });
        } else if (ch === '}' || ch === ']') {
            if (frames.pop()?.end !== ch) throw new SyntaxError('Unbalanced JSON container.');
        } else if (ch === ',' && frames.length === 1 && frames[0].end === ']') {
            // Position and previous complete array prefix are metadata only.
            // Never include the duplicate name or source text in an error.
            ++actualPosition;
            prefixEnd = i;
        }
    }
    return JSON.parse(text);
}
