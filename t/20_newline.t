use v5.14;
use warnings;
use utf8;
use open IO => 'utf8', ':std';
use Test::More 0.98;

use Text::ANSI::Fold ':constants';

# A line which ends with a newline is not folded there: nothing moves
# over the newline.

my @word = (boundary => 'word');
my @all  = (linebreak => LINEBREAK_ALL);

for my $nl ("\n", "\r\n", "\0", "\x0b", "\x{2028}", "\x{2029}") {
    my $name = join ' ', map { sprintf "%02X", ord } split //, $nl;
    for my $test (
	[ "word boundary", "ab word", "abc def", @word ],
	[ "space boundary", "ab word", "abc def", boundary => 'space' ],
	[ "run-out", "ab「", "abc", @all ],
	[ "run-in", "abc", ")def", @all ],
	[ "run-in with color", "abc", "\e[31m)\e[mdef", @all ],
	) {
	my($label, $line, $rest, @opt) = @$test;
	my($folded, $remain) =
	    Text::ANSI::Fold->new(width => 20, @opt)->fold("$line$nl$rest");
	is($folded, "$line$nl", "$label: $name");
	is($remain, $rest, "$label: $name: rest");
    }
}

# a full line before the newline
is_deeply([ Text::ANSI::Fold->new(width => 3, @word, @all)->fold("abc\n)def") ],
	  [ "abc\n", ")def", 3 ], "full line");

# the color is closed on the line and opened again on the next
is_deeply([ Text::ANSI::Fold->new(width => 20, @word)->fold("ab \e[31mword\nabc\e[m") ],
	  [ "ab \e[31mword\e[m\n", "\e[31mabc\e[m", 7 ], "color over the newline");

# a line also ends before a form feed, which is left in the rest
for my $test (
    [ "word boundary", "ab word", "\fabc def", @word ],
    [ "space boundary", "ab word", "\fabc def", boundary => 'space' ],
    [ "run-out", "ab「", "\fabc", @all ],
    [ "run-out with reset", "ab\e[31m「\e[m", "\fabc", @all ],
    [ "run-in", "abc", "\f)def", @all ],
    ) {
    my($label, $line, $rest, @opt) = @$test;
    my($folded, $remain) =
	Text::ANSI::Fold->new(width => 20, @opt)->fold("$line$rest");
    is($folded, $line, "$label: 0C");
    is($remain, $rest, "$label: 0C: rest");
}

# the prefix is not text before the form feed
is_deeply([ Text::ANSI::Fold->new(width => 10, prefix => '> ', text => "abc\fdef")->chops ],
	  [ "abc", "> \fdef" ], "form feed after the prefix");

done_testing;
