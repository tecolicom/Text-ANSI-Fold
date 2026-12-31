use v5.14;
use warnings;
use utf8;
use open IO => 'utf8', ':std';
use Test::More;
use Text::ANSI::Fold qw(:constants);

# boundary => 'word': a period between word characters, a comma or a
# colon between digits, and an apostrophe, are inside a word.

my $fold = Text::ANSI::Fold->new(
    boundary  => 'word',
    linebreak => LINEBREAK_ALL,
    runin     => 4,
    runout    => 4,
);

sub chops {
    my($text, $width, @opt) = @_;
    [ $fold->text($text)->chops(width => $width, @opt) ];
}

# the folding point before and after the period, and in the digits
for my $w (7 .. 11) {
    is(chops('pi is 3.1415 or so.', $w)->[0], 'pi is ', "3.1415: $w");
}
is(chops('pi is 3.1415 or so.', 12)->[0], 'pi is 3.1415 ', '3.1415: 12');
is(chops('pi is 3.1415 or so.', 7, linebreak => LINEBREAK_NONE)->[0], 'pi is ',
   '3.1415: without run-in');

is(chops('see foo.txt now', $_)->[0], 'see ', "foo.txt: $_") for 7 .. 10;
is(chops('is 1,234,567 yen', $_)->[0], 'is ', "1,234,567: $_") for 10, 11;

is(chops('at 12:30 now', $_)->[0], 'at ', "12:30: $_") for 5 .. 7;
for my $q ("'", '’') {
    is(chops("and that${q}s it", $_)->[0], 'and ', "that${q}s: $_") for 8, 9;
    is(chops("the users${q} name", 9)->[0], "the users${q} ", "${q} at the end of a word")
	if $q eq '’';
}

is(chops("in 1990's", 8)->[0], 'in ', 'apostrophe after a digit');
is(chops("is 1’234’567 yes", $_)->[0], 'is ', "1’234’567: $_") for 10, 11;

# not inside a word
is(chops('it is so. Next', 8)->[0],  'it is so. ', 'period before a space: run-in');
is(chops('it is 3.', 7)->[0],        'it is 3.',   'period at the end');
is(chops('値は 3.です', 6)->[0],     '値は 3.',    'period before a wide character');
is(chops('it is so,and', 8)->[0],    'it is so,',  'comma between letters');
is(chops('it is 3,and', 7)->[0],     'it is 3,',   'comma before a letter');
is(chops('it is 3..5', 7)->[0],      'it is 3..',  'two periods');
is(chops('and .5678 is', 7)->[0],    'and .',      'period after a space');

is(chops('see note:it', 9)->[0],     'see note:',  'colon between letters');

# too long for a line: divided as without the marks
is_deeply(chops('v 1,2,3,4,5,6,7,8,9', 7), [ 'v 1,2,3,', '4,5,6,7,', '8,9' ],
	  'a list longer than the width');
is_deeply(chops('at www.example.com', 10), [ 'at www.', 'example.', 'com' ],
	  'a name longer than the width');

# the other boundaries are not changed
is((Text::ANSI::Fold->new(linebreak => LINEBREAK_ALL, runin => 4, runout => 4)
   ->text('pi is 3.1415')->chops(width => 7))[0], 'pi is 3.', 'no boundary');
is(chops('pi is 3.1415', 8, boundary => 'space')->[0], 'pi is ', 'boundary => space');

# colors
is(chops("pi is \e[31m3.1415\e[m or", 8)->[1], "\e[31m3.1415\e[m ", 'a number in color');
is(chops("pi is 3\e[31m.1415\e[m", 7)->[0] =~ s/\e\[[\d;]*m//gr, 'pi is 3.',
   'a color is a boundary');
is(chops("see m\e[31m.txt\e[m", 6)->[0] =~ s/\e\[[\d;]*m//gr, 'see m.',
   'the end of a sequence is not a character');

done_testing;
