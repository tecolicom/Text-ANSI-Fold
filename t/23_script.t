use v5.14;
use warnings;
use utf8;
use open IO => 'utf8', ':std';
use Test::More;
use Unicode::Normalize qw(NFD);
use Text::ANSI::Fold qw(:constants);
use Text::VisualWidth::PP qw(vwidth);

# boundary => 'word' in languages other than English

my $fold = Text::ANSI::Fold->new(
    boundary  => 'word',
    linebreak => LINEBREAK_ALL,
    runin     => 4,
    runout    => 4,
);

# The text is kept in one line in "aa TEXT bb" at any width which has
# room for it.
sub kept {
    my($text, $name) = @_;
    my $width = vwidth($text);
    my @bad = grep {
	my @line = $fold->text("aa $text bb")->chops(width => $_);
	not grep { index($_, $text) >= 0 } @line;
    } $width + 1 .. $width + 7;
    ok(!@bad, $name) or diag "divided at the width of @bad";
}

# letters
kept('élève',       'French');
kept(NFD('élève'),  'decomposed letters');
kept(NFD('Việt'),   'Vietnamese, decomposed');
kept('слово',       'Russian');
kept("п\x{2bc}ять", 'Ukrainian with a modifier letter');
kept('Հայաստան',    'Armenian');
kept('Ինչպե՞ս',     'Armenian with a mark');
kept('საქართველო',  'Georgian');
kept('שלום',        'Hebrew');
kept('צה״ל',        'Hebrew with gershayim');
kept('السلام',      'Arabic');
kept("می\x{200c}خواهم", 'Persian with ZWNJ');
kept('नमस्ते',      'Hindi');
kept('வணக்கம்',     'Tamil');
kept('ኢትዮጵያ',      'Ethiopic');
kept('사용하지',    'Korean');

# marks in a word
kept('l’homme',     'French apostrophe');
kept('dell’arte',   'Italian apostrophe');
kept('п’ять',       'Ukrainian apostrophe');
kept('1.234,56',    'German number');
kept('1’234’567',   'Swiss number');
kept('col·lecció',  'Catalan');
kept('z.B.',        'German abbreviation');

# no-break spaces
kept("bonjour\xa0!",         'French: before !');
kept("\xab\xa0mot\xa0\xbb",  'French: inside quotes');
kept("1\xa0234\xa0567",      'French number');
kept("1\x{202f}234\x{202f}567", 'French number with narrow spaces');
kept("100\xa0€",             'before a currency sign');
kept("z.\xa0B.",             'German abbreviation with a space');
kept("себя:\xa0—",           'Russian: before a dash');
kept("100\xa0円", 'wide characters');

# written without spaces between words
sub first {
    ($fold->text(shift)->chops(width => shift))[0];
}
is(first('aa สวัสดีครับ', 7),    'aa สวัสดี', 'Thai is divided');
is(first('aa 日本語の文章', 8),  'aa 日本',   'Japanese is divided');
is(first('aa ｶﾀｶﾅﾓｼﾞ', 7),       'aa ｶﾀｶﾅ',   'halfwidth kana is divided');

# too long for a line
is(first("aa 1\xa0234\xa0567\xa0890", 10), "aa 1\xa0234\xa0",
   'no-break spaces in what is longer than the width');

done_testing;
