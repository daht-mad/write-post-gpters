#!/usr/bin/env python3
"""
Markdown to Bettermode-compatible HTML converter

Simple converter focusing on Bettermode's supported tags:
- Headings (h1-h6)
- Bold, italic
- Links
- Lists (ul, ol)
- Paragraphs
- Line breaks
"""

import sys
import re
from pathlib import Path


def markdown_to_html(md_text: str) -> str:
    """Convert Markdown to HTML with Bettermode-compatible tags"""
    
    lines = md_text.split('\n')
    html_lines = []
    in_code_block = False
    in_list = False
    list_type = None
    
    for line in lines:
        # Code blocks (skip for now - Bettermode doesn't support well)
        if line.strip().startswith('```'):
            in_code_block = not in_code_block
            continue
        if in_code_block:
            continue
            
        # Empty lines
        if not line.strip():
            if in_list:
                html_lines.append(f'</{list_type}>')
                in_list = False
                list_type = None
            html_lines.append('<br>')
            continue
        
        # Headings
        if line.startswith('#'):
            if in_list:
                html_lines.append(f'</{list_type}>')
                in_list = False
                list_type = None
                
            level = len(line) - len(line.lstrip('#'))
            level = min(level, 6)
            text = line.lstrip('#').strip()
            text = inline_formatting(text)
            html_lines.append(f'<h{level}>{text}</h{level}>')
            continue
        
        # Unordered list
        if line.strip().startswith('- ') or line.strip().startswith('* '):
            if not in_list or list_type != 'ul':
                if in_list:
                    html_lines.append(f'</{list_type}>')
                html_lines.append('<ul>')
                in_list = True
                list_type = 'ul'
            text = re.sub(r'^[\s\-\*]+', '', line).strip()
            text = inline_formatting(text)
            html_lines.append(f'<li>{text}</li>')
            continue
        
        # Ordered list
        if re.match(r'^\d+\.\s', line.strip()):
            if not in_list or list_type != 'ol':
                if in_list:
                    html_lines.append(f'</{list_type}>')
                html_lines.append('<ol>')
                in_list = True
                list_type = 'ol'
            text = re.sub(r'^\d+\.\s+', '', line).strip()
            text = inline_formatting(text)
            html_lines.append(f'<li>{text}</li>')
            continue
        
        # Regular paragraph
        if in_list:
            html_lines.append(f'</{list_type}>')
            in_list = False
            list_type = None
        
        text = line.strip()
        text = inline_formatting(text)
        html_lines.append(f'<p>{text}</p>')
    
    # Close any open list
    if in_list:
        html_lines.append(f'</{list_type}>')
    
    return '\n'.join(html_lines)


def inline_formatting(text: str) -> str:
    """Apply inline formatting (bold, italic, links)"""
    
    # Links: [text](url) -> <a href="url">text</a>
    text = re.sub(r'\[([^\]]+)\]\(([^\)]+)\)', r'<a href="\2">\1</a>', text)
    
    # Bold: **text** or __text__ -> <strong>text</strong>
    text = re.sub(r'\*\*(.+?)\*\*', r'<strong>\1</strong>', text)
    text = re.sub(r'__(.+?)__', r'<strong>\1</strong>', text)
    
    # Italic: *text* or _text_ -> <em>text</em>
    text = re.sub(r'\*(.+?)\*', r'<em>\1</em>', text)
    text = re.sub(r'_(.+?)_', r'<em>\1</em>', text)
    
    # Inline code: `code` -> <code>code</code>
    text = re.sub(r'`([^`]+)`', r'<code>\1</code>', text)
    
    return text


def main():
    if len(sys.argv) < 2:
        print("Usage: python3 markdown-to-html.py <input.md> [output.html]")
        sys.exit(1)
    
    input_file = Path(sys.argv[1])
    
    if not input_file.exists():
        print(f"Error: {input_file} not found")
        sys.exit(1)
    
    md_text = input_file.read_text(encoding='utf-8')
    html_text = markdown_to_html(md_text)
    
    if len(sys.argv) >= 3:
        output_file = Path(sys.argv[2])
        output_file.write_text(html_text, encoding='utf-8')
        print(f"✅ HTML saved to {output_file}")
    else:
        print(html_text)


if __name__ == '__main__':
    main()
