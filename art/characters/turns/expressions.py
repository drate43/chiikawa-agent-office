"""Secondary residents' face pieces. Projected onto their own heads by portrait()."""
from typing import NamedTuple


class Reaction(NamedTuple):
    mouth: str = ''
    eyes: str = ''
    blink: bool = False


def sculpt(c, oval, stroke, ink, pink, glint, ex, ez, mz):
    # The three marks above Shisa's and Rakko's muzzles include a separate nose.
    # Keep it visible when the lower lip changes.
    rx, rz = {
        'kani': (.054, .066), 'rakko': (.043, .036), 'kurimanju': (.045, .040),
        'momonga': (.075, .063), 'shisa': (.050, .050),
    }[c]
    oval('Startle', ink, 0, mz-.024, rx, rz, .043)
    if c in ('kani', 'momonga', 'shisa'):
        oval('Startle', pink, 0, mz-.041, rx*.55, rz*.46, .058)
    depth = {'kani':.041, 'kurimanju':.017, 'momonga':.045,
             'rakko':.013, 'shisa':.026}[c]
    stroke('Hesitate', ink, [(-rx*1.31,mz-.036),(0,mz+depth-.036),
                            (rx*1.31,mz-.036)], .016, .045)
    if c in ('kani','rakko'):
        stroke('QuietChin',ink,[(-.024,mz-.097),(0,mz-.105),(.024,mz-.097)],.013)
    if c == 'rakko':
        # Attentive, round eyes while keeping the scar and collar (TV 249).
        for x in (-ex, ex):
            oval('Watch', ink, x, ez, .096, .096, .022)
            oval('Watch', glint, x-.004, ez+.035, .061, .038, .039)
            stroke('Watch', glint, [(x-.05,ez-.046),(x,ez-.077),(x+.05,ez-.045)], .009, .042)
    if c == 'kani':
        # Dark mouth and a small break between the teeth as the headband moves (TV 341).
        oval('Greeting', ink, 0, mz-.065, .069, .097, .021)
        for x in (-.029,0,.029):
            oval('Greeting', glint, x, mz-.040, .017, .022, .039)
        stroke('Greeting',ink,[(-.022,mz-.19),(0,mz-.20),(.022,mz-.19)],.013)


def reaction(c, clip, i, blink):
    if clip in ('surprised','codex_surprised'):
        # Keep a distinct release, including on clips which hold their last frame.
        if c == 'rakko':
            return Reaction('Startle' if i in (2,3) else 'QuietChin', 'Watch')
        if c == 'momonga':
            return Reaction('Startle' if 1 <= i <= 5 else '', 'RoundEye' if i <= 5 else '')
        if c == 'kurimanju':
            return Reaction('Startle' if i in (2,3,4) else '')
        if c == 'kani':
            return Reaction('Startle' if i in (1,2,3,4) else 'QuietChin')
        return Reaction('Startle' if i in (1,2,3) else '', blink=i==5)
    if clip == 'codex_disappointed':
        return Reaction('Hesitate', blink=False)
    if clip == 'celebrating':
        if c == 'kani':
            return Reaction('Greeting', blink=i in (3,4,5))
        if c == 'shisa':
            return Reaction(blink=2 <= i <= 5)
        if c == 'kurimanju':
            return Reaction()
        if c == 'rakko':
            return Reaction('QuietChin' if i in (0,1,6,7) else '', 'Watch')
    if c == 'kani':
        if clip == 'kani_v1_signature_reaction':
            return Reaction('Greeting' if 2 <= i <= 5 else 'QuietChin')
        if clip in ('kani_v1_book', 'studying', 'qualification_exam'):
            return Reaction('QuietChin', blink=blink)
        if clip == 'kani_v1_offer':
            return Reaction('Greeting' if 2 <= i <= 4 else 'QuietChin')
    if c == 'rakko' and clip in ('rakko_v1_mentor','rakko_v1_read','studying','waiting'):
        return Reaction('QuietChin', 'Watch')
    if c == 'momonga' and clip in ('studying','context_studying','qualification_exam'):
        return Reaction(blink=i==6)
    if c == 'shisa' and clip == 'shisa_v1_serve':
        return Reaction(blink=i in (3,4,5))
    return Reaction(blink=blink)
