"""The site's shared colour tokens, in the enamel palette, written into the three places the tests hold together:
site/css/site.css, app/android/.../ui/Tokens.kt, app/ios/.../Palette.swift. Run from the repo root."""
import re
D = dict(zip('snow paper ink muted rule glacier grid lift casing p-green p-blue p-red p-black on-board accent on-accent dash sky1 sky2 water water-edge road road-main vill contour contour-i peak ls-dark sn1 sn2 sn3 bp-paper bp-paper2 bp-ink bp-muted bp-strip bp-on-strip bp-acc'.split(),
 'F1F6F5 FFFFFF 0A1F26 3F5A61 C5D4D2 0A7A73 DCE8E6 2B444B FFFFFF 148046 1B5FC9 C92A23 0A1F26 FFFFFF 0A7A73 FFFFFF 6A8387 CFE6EA F1F6F5 7FC4D6 4C9DB4 A39C90 877E70 E6DCC8 7F9A9C 5C7A7E 2F474E 0B3840 FFFFFF EEF5F4 CBDCDB F1F6F5 FFFFFF 0A1F26 3F5A61 2440A8 FFFFFF 2440A8'.split()))
N = dict(zip(D, '07222A 0E3039 EAF5F3 A3C0C2 2B535B 63E0D2 0F303A C6DADB 07222A 4FD893 6CB4FF FF776A EAF5F3 07222A FFC02E 0A1F26 6E979C 051A21 0E3039 1F6478 4796AC 6C675E 8D8576 37352E 4C7078 7198A0 C6DADB 0B3840 E6F1F0 C5D8D8 96B2B5 0E3039 123A44 EAF5F3 A3C0C2 3A55C4 FFFFFF 9FB2FF'.split()))
SN = 'B9CBCB'
p = 'site/css/site.css'; s = open(p).read()
i = s.index(':root{\n'); j = s.index('@media (prefers-color-scheme: dark){:root:not'); k = s.index('html,body{height:100%}')
def sub(t, m, full):
    for key, v in m.items(): t = re.sub(rf'(--{key}:)#[0-9A-Fa-f]{{6}}\b', rf'\g<1>#{v}', t)
    return t
s = s[:i]+sub(s[i:j], D, 1).replace('--sn-edge:#C3D0DD', f'--sn-edge:#{SN}')+sub(s[j:k], N, 1)+s[k:]; open(p, 'w').write(s)
KT = {'p-green':'green','p-blue':'blue','p-red':'red','p-black':'black','on-board':'onBoard','on-accent':'onAccent','water-edge':'waterEdge','road-main':'roadMain','vill':'village','contour-i':'contourI','ls-dark':'lsDark','bp-paper':'bpPaper','bp-paper2':'bpPaper2','bp-ink':'bpInk','bp-muted':'bpMuted','bp-strip':'bpStrip','bp-on-strip':'bpOnStrip','bp-acc':'bpAccent'}
p = 'app/android/app/src/main/java/io/github/pini236/skiapp/ui/Tokens.kt'; s = open(p).read(); a = s.index('val DayColors'); b = s.index('val NightColors'); c = s.index('/** Type: Karantina')
def kt(t, m):
    for key, v in m.items(): t = re.sub(rf'\b{KT.get(key,key)} = Color\(0x[0-9A-F]{{8}}\)', f'{KT.get(key,key)} = Color(0xFF{v})', t)
    return t
s = s[:a]+kt(s[a:b], D).replace('snEdge = Color(0xFFC3D0DD)', f'snEdge = Color(0xFF{SN})')+kt(s[b:c], N)+s[c:]; open(p, 'w').write(s)
p = 'app/ios/Packages/GudiCore/Sources/GudiDomain/Palette.swift'; s = open(p).read(); a = s.index('static let day'); b = s.index('static let night')
def sw(t, m):
    for key, v in m.items(): t = re.sub(rf'\b{KT.get(key,key)}: 0x[0-9A-F]{{6}}', f'{KT.get(key,key)}: 0x{v}', t)
    return t
s = s[:a]+sw(s[a:b], D).replace('snEdge: 0xC3D0DD', f'snEdge: 0x{SN}')+sw(s[b:], N); open(p, 'w').write(s)
