use strict;
use Test::More 0.98;
use utf8;

use Text::ANSI::Fold qw(ansi_fold);

sub folded {
    my($folded, $rest) = ansi_fold(@_);
    $folded;
}

$_ = "12345678901234567890123456789012345678901234567890";
is(folded($_, 1), "1",             "ASCII: 1");
is(folded($_, 10), "1234567890",   "ASCII: 10");
is(folded($_, length), $_,         "ASCII: just");
is(folded($_, length($_) * 2), $_, "ASCII: long");
is(folded($_, -1), $_,             "ASCII: negative");

$_ = "１２３４５６７８９０１２３４５６７８９０１２３４５６７８９０";
is(folded($_, 1), "１", "WIDE: 1");
is(folded($_, 2), "１", "WIDE: 2");
is(folded($_, 10), "１２３４５",    "WIDE: 10");
is(folded($_, length($_) * 2), $_, "WIDE: just");
is(folded($_, length($_) * 4), $_, "WIDE: long");

is(folded($_, 9), "１２３４",    "WIDE: one short");
is(folded($_, 11), "１２３４５", "WIDE: one over");

$_ = "aaa/bbb/cccdddeeefff";
is(folded($_, 5), "aaa/b",   "boundary: none 5");
is(folded($_, 6), "aaa/bb",  "boundary: none 6");
is(folded($_, 7), "aaa/bbb", "boundary: none 7");

is(folded($_, 5, boundary => 'word'), "aaa/",      "boundary: word 5");
is(folded($_, 6, boundary => 'word'), "aaa/",      "boundary: word 6");
is(folded($_, 7, boundary => 'word'), "aaa/bbb",   "boundary: word 7");
is(folded($_, 9, boundary => 'word'), "aaa/bbb/c", "boundary: word 9");

configure Text::ANSI::Fold boundary => 'word';
is(folded($_, 5), "aaa/",      "config boundary: word 5");
is(folded($_, 6), "aaa/",      "config boundary: word 6");
is(folded($_, 7), "aaa/bbb",   "config boundary: word 7");
is(folded($_, 9), "aaa/bbb/c", "config boundary: word 9");

Text::ANSI::Fold->configure(width => 6);
is(folded($_), "aaa/",   "config width: word 6");
is(folded($_, undef, padding => 1), "aaa/  ",   "config width: padding");
is(folded($_, undef, padding => 1, padchar => '-'),
   "aaa/--", "config width: padding, padchar");

$_ = "000 000 000";
is(folded($_, 5, boundary => 'word'), "000 ",    "boundary: check 0");
is(folded($_, 6, boundary => 'word'), "000 ",    "boundary: check 0");
is(folded($_, 7, boundary => 'word'), "000 000", "boundary: check 0");

$_ = "사용하지 않은 데이터는";
is(folded($_,  8, boundary => 'word'), "사용하지", "boundary: check Hangul");
is(folded($_,  9, boundary => 'word'), "사용하지 ", "boundary: check Hangul");
is(folded($_, 10, boundary => 'word'), "사용하지 ", "boundary: check Hangul");
is(folded($_, 11, boundary => 'word'), "사용하지 ", "boundary: check Hangul");
is(folded($_, 12, boundary => 'word'), "사용하지 ", "boundary: check Hangul");
is(folded($_, 13, boundary => 'word'), "사용하지 않은", "boundary: check Hangul");
is(folded($_, 14, boundary => 'word'), "사용하지 않은 ", "boundary: check Hangul");

# CJK punctuation is Hangul by Script_Extensions, but not a word character
$_ = "地区」78、「extractor」";
is(folded($_, 14, boundary => 'word'), "地区」78、「", "boundary: CJK punctuation");
$_ = "地区。extractor";
is(folded($_, 10, boundary => 'word'), "地区。", "boundary: CJK full stop");

configure Text::ANSI::Fold width => 0, boundary => '';
$_ = "__________aaa bbb/ccc ddd";

is(folded($_, 15, boundary => 'space'), "__________aaa ", "boundary: space 15");
is(folded($_, 16, boundary => 'space'), "__________aaa ", "boundary: space 16");
is(folded($_, 17, boundary => 'space'), "__________aaa ", "boundary: space 17");
is(folded($_, 19, boundary => 'space'), "__________aaa ", "boundary: space 19");
is(folded($_, 21, boundary => 'space'), "__________aaa bbb/ccc", "boundary: space 21");

configure Text::ANSI::Fold boundary => 'space';
is(folded($_, 15), "__________aaa ", "config boundary: space 15");
is(folded($_, 16), "__________aaa ", "config boundary: space 16");
is(folded($_, 17), "__________aaa ", "config boundary: space 17");
is(folded($_, 19), "__________aaa ", "config boundary: space 19");
is(folded($_, 21), "__________aaa bbb/ccc", "config boundary: space 19");

# "space" keeps words of the same scripts as "word" does
for my $boundary (qw(word space)) {
    my @opt = (boundary => $boundary);
    $_ = "этих мягких";
    is(folded($_,  8, @opt), "этих ", "boundary: $boundary Cyrillic");
    is(folded($_, 11, @opt), "этих мягких", "boundary: $boundary Cyrillic fit");
    $_ = "την ψυχή";
    is(folded($_,  6, @opt), "την ", "boundary: $boundary Greek");
    $_ = "세계 여러분";
    is(folded($_,  8, @opt), "세계 ", "boundary: $boundary Hangul");
}
$_ = "это по-русски, да";
is(folded($_, 10, boundary => 'space'), "это ", "boundary: space Cyrillic with punctuation");
is(folded($_, 10, boundary => 'word'), "это по-", "boundary: word Cyrillic with punctuation");
# no word boundary in Japanese text
$_ = "日本語、「文章」";
is(folded($_, 10, boundary => 'space'), "日本語、「", "boundary: space CJK");

# "space" takes anything but spaces and wide characters
{
    my @opt = (boundary => 'space');
    is(folded("aaa bb\x{a0}cc", 8, @opt), "aaa ", "boundary: space NO-BREAK SPACE");
    is(folded("aaa bb\x{202f}cc", 8, @opt), "aaa ", "boundary: space NARROW NO-BREAK SPACE");
    is(folded("aaaa\x{200b}bbbb", 6, @opt), "aaaa\x{200b}", "boundary: space ZERO WIDTH SPACE");
    is(folded("это «да»", 6, @opt), "это ", "boundary: space quotation marks");
    is(folded("aaa b\x{2014}cc", 6, @opt), "aaa ", "boundary: space EM DASH");
    is(folded("שלום עולם", 7, @opt), "שלום ", "boundary: space Hebrew");
    is(folded("ab ｱｲｳｴｵ", 5, @opt), "ab ｱｲ", "boundary: space halfwidth kana");
    is(folded("ab ＡＢＣ", 7, @opt), "ab ＡＢ", "boundary: space fullwidth Latin");
}

# combining characters are not separated from a wide character
for my $boundary (qw(word space)) {
    for my $mark ("\x{301}", "\x{FE0F}", "\x{E0100}") {
	my $head = "日本葛$mark";
	is(folded("${head}abcdef", 8, boundary => $boundary), $head,
	   sprintf "boundary: %s U+%04X after a wide character", $boundary, ord $mark);
    }
}

done_testing;
