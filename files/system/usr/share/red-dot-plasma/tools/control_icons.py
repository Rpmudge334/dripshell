#!/usr/bin/env python3
"""Fine-line control buttons for NonDot Launcher. Usage: control_icons.py ICONS_DIR
The launcher's own ones are replaced."""
import sys,pathlib
d=pathlib.Path(sys.argv[1]); r='stroke="#E5202A"'; f='fill="#E5202A" stroke="none"'
frame='<rect x="17" y="20" width="30" height="24" rx="4.5"/><path d="M35 20V44"/>'
I={
"ajustes":f'<path d="M20 24H44M20 32H44M20 40H44"/><circle cx="37" cy="24" r="3.2" fill="#fff"/><circle cx="26" cy="32" r="3.2" {f}/><circle cx="34" cy="40" r="3.2" fill="#fff"/>',
"apagar":f'<path d="M25 22.6A12 12 0 1 0 39 22.6"/><path d="M32 18V31" {r}/>',
"buscar":f'<circle cx="30" cy="30" r="9.5"/><path d="M37 37L44.5 44.5" {r}/>',
"cambiar-usuario":f'<circle cx="28" cy="26" r="5.5"/><path d="M17.5 44a10.5 10.5 0 0 1 21 0"/><path d="M37 20.8a5.5 5.5 0 0 1 0 10.4M41 35.2A10.5 10.5 0 0 1 46.5 44" {r}/>',
"cerrar-sesion":f'<path d="M32 19H24a4 4 0 0 0-4 4V41a4 4 0 0 0 4 4H32"/><path d="M29 32H46M40 26L46 32L40 38" {r}/>',
"cerrar":'<path d="M23 23L41 41M41 23L23 41"/>',
"reiniciar":f'<path d="M43 27.5A12 12 0 1 0 44 32"/><path d="M44 19.5V27.5H36" {r}/>',
"suspender":'<path d="M43.5 35.5A12.5 12.5 0 1 1 28.5 20.5A10 10 0 0 0 43.5 35.5z"/>',
"vista-lista":f'<path d="M27 23H45M27 32H45M27 41H45"/><circle cx="20" cy="23" r="1.8" {f}/><circle cx="20" cy="32" r="1.8" fill="#fff" stroke="none"/><circle cx="20" cy="41" r="1.8" fill="#fff" stroke="none"/>',
"vista-rejilla":f'<rect x="20" y="20" width="10" height="10" rx="2.5"/><rect x="34" y="20" width="10" height="10" rx="2.5" {r}/><rect x="20" y="34" width="10" height="10" rx="2.5"/><rect x="34" y="34" width="10" height="10" rx="2.5"/>',
"mono-off":f'<circle cx="32" cy="32" r="12"/><path d="M32 20a12 12 0 0 1 0 24z" {f}/>',   # now in colour
"mono-on":'<circle cx="32" cy="32" r="12"/><path d="M32 20a12 12 0 0 1 0 24z" fill="#fff"/>',
# right side of the launcher: 0 media player, 1 category cards, 2 nothing
"zona-0":frame+f'<path d="M38.6 27.6L44 32L38.6 36.4z" {f}/>',
"zona-1":frame+f'<path d="M39 27H43M39 32H43M39 37H43" {r}/>',
"zona-2":frame,
}
for n,x in I.items():
    (d/f"{n}.svg").write_text(f'<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64" viewBox="0 0 64 64"><circle cx="32" cy="32" r="30.5" fill="#17181B" stroke="#fff" stroke-opacity=".18"/><g fill="none" stroke="#fff" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round">{x}</g></svg>\n')
