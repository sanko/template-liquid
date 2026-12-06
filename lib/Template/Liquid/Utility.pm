package Template::Liquid::Utility;
use experimental 'signatures';
use strict;
use warnings;
our $VERSION         = '1.0.23';
our $FilterSeparator = qr[\s*\|\s*]o;
my $ArgumentSeparator = qr[,]o;
our $FilterArgumentSeparator    = qr[\s*:\s*]o;
our $VariableAttributeSeparator = qr[\.]o;
our $TagStart                   = qr[(?:\s*{%-\s*|{%\s*)]o;
our $TagEnd                     = qr[(?:\s*-%}\s*|\s*%})]o;
our $VariableSignature          = qr{\(?[\w\-\.\[\]]\)?}o;
my $VariableSegment = qr[[\w\-]\??]ox;
our $VariableStart = qr[(?:\s*\{\{-\s*|\{\{-?\s*)]o;
our $VariableEnd   = qr[(?:\s*-?}}\s*?|\s*}})]o;
my $QuotedString = qr/"(?:[^"\\]|\\.)*"|'(?:[^'\\]|\\.)*'/o;
our $QuotedFragment = qr/${QuotedString}|(?:[^\s,\|'"]|${QuotedString})+/o;
my $StrictQuotedFragment = qr/"[^"]+"|'[^']+'|[^\s,\|,\:,\,]+/o;
my $FirstFilterArgument
    = qr/${FilterArgumentSeparator}(?:${StrictQuotedFragment})/o;
my $OtherFilterArgument
    = qr/${ArgumentSeparator}(?:${StrictQuotedFragment})/o;
my $SpacelessFilter
    = qr/${FilterSeparator}(?:${StrictQuotedFragment})(?:${FirstFilterArgument}(?:${OtherFilterArgument})*)?/o;
our $Expression    = qr/(?:${QuotedFragment}(?:${SpacelessFilter})*)/o;
our $TagAttributes = qr[(\w+)(?:\s*\:\s*(${QuotedFragment}))?]o;
our $VariableParser
    = qr[${VariableStart}([\w\.]+)(?:\s*\|\s*(.+)\s*)?${VariableEnd}$]so;
our $VariableFilterArgumentParser = qr[
 (?:
	(?:\s*,\s*)?
	(?:
	   ((?:\")(?:[^\\\"]*(?:\\.[^\\\"]*)*)(?:\"))
	  |((?:\')(?:[^\\\']*(?:\\.[^\\\']*)*)(?:\'))
	  |(?:([^,]+)(?:\s*,\s*)?)
	)
)]smx;
our $TagMatch = qr[^${Template::Liquid::Utility::TagStart}   # {%
                                (.+?)                              # etc
                              ${Template::Liquid::Utility::TagEnd} # %}
                             $]sox;
our $VarMatch = qr[^${Template::Liquid::Utility::VariableStart} # {{
                        (.+?)                           #  stuff + filters?
                    ${Template::Liquid::Utility::VariableEnd}   # }}
                $]sox;

# What $TagMatch and $VarMatch capture from a token, or undef where they do
# not match, in linear time. Both are ^Start(.+?)End$, and the \s* at the
# inner edge of each end made them backtrack across whitespace in a tag.
#
# The end must close the token: "-%}" and any whitespace, or "%}" and at most
# a final newline (what $ allows), or "}}" with an optional "-" before it and
# any whitespace after. The lazy body ends at the first position from which
# only whitespace stands before that close. The opening's trailing \s* takes
# all the whitespace, and gives some back only when the body would otherwise
# be empty, as in "{% %}".
sub match_tag {
    my $t = shift;
    return if index($t, '{%') < 0;
    my $len = length $t;
    my $end = _trim_end($t);
    my @close;
    push @close, $end - 3
        if $end >= 3 && substr($t, $end - 3, 3) eq '-%}';
    push @close, $len - 2 if $len >= 2 && substr($t, -2) eq '%}';
    push @close, $len - 3 if $len >= 3 && substr($t, -3) eq "%}\n";
    return if !@close;
    my @heads;
    my $lead = _space_from($t, 0);
    push @heads, $lead + 3 if substr($t, $lead, 3) eq '{%-';
    push @heads, 2         if substr($t, 0,     2) eq '{%';
    return _match_body($t, \@heads,
                       [map { [_space_back($t, $_), $_] } @close]);
}

sub match_var {
    my $t = shift;
    return if index($t, '{{') < 0;
    my $end = _trim_end($t);
    return if $end < 2 || substr($t, $end - 2, 2) ne '}}';
    my $k = $end - 2;
    my $c = $k >= 1 && substr($t, $k - 1, 1) eq '-' ? $k - 1 : $k;
    my @heads;
    my $lead = _space_from($t, 0);
    push @heads, $lead + 3 if substr($t, $lead, 3) eq '{{-';

    if (substr($t, 0, 2) eq '{{') {
        push @heads, 3 if substr($t, 2, 1) eq '-';
        push @heads, 2;
    }
    return _match_body($t, \@heads, [[_space_back($t, $c), $k]]);
}

# For each opening in turn, and each split of its whitespace from the most,
# the body runs to the earliest close [from, at] it can reach with at least
# one character.
sub _match_body {
    my ($t, $heads, $closes) = @_;
    for my $m (@$heads) {
        for (my $h = _space_from($t, $m); $h >= $m; $h--) {
            my $e;
            for my $close (@$closes) {
                my ($from, $at) = @$close;
                my $here = $from > $h + 1 ? $from : $h + 1;
                $e = $here if $here <= $at && (!defined $e || $here < $e);
            }
            return substr($t, $h, $e - $h) if defined $e;
        }
    }
    return;
}

sub _space_from {
    my ($t, $at) = @_;
    pos($t) = $at;
    $t =~ m[\G\s*]gc;
    return pos($t);
}

sub _space_back {
    my ($t, $at) = @_;
    $at-- while $at > 0 && substr($t, $at - 1, 1) =~ m[\s];
    return $at;
}
sub _trim_end { _space_back($_[0], length $_[0]) }

# Splits a template into text, {% tag %} and {{ variable }} tokens. It returns
# exactly what this split did, in linear time:
#
#   split qr[(${TagStart}.+?${TagEnd}
#            |${VariableStart}.+?(?:\s*-}}?\s*|}})
#            |\{\{|\{\%)]sx
#
# The regex backtracked on an unclosed tag and on runs of whitespace.
# State for one call of tokenize, which never recurses: the template, and
# what its searches have found so far.
my ($src, $len, %found_from, %found_at);

sub tokenize {

    # A copy, as a string: an object that overloads "" would otherwise be
    # turned into one at every index() and substr(), and could re-enter.
    ($src, %found_from, %found_at) = ((shift || '') . '');
    $len = length $src;
    my @tokens;
    my $pos = 0;
    while ($pos < $len) {
        my $tag = _find('{%', $pos);
        my $var = _find('{{', $pos);
        last if $tag < 0 && $var < 0;
        my $is_tag = $tag >= 0 && ($var < 0 || $tag < $var);
        my $b      = $is_tag ? $tag       : $var;
        my $close  = $is_tag ? \&_tag_end : \&_var_end;
        my ($start, $end) = ($b);

        # A dashed opening also takes the whitespace before it.
        if (substr($src, $b + 2, 1) eq '-') {
            $end   = $close->($b + 3);
            $start = _space_start($b, $pos) if defined $end;
        }
        $end //= $close->($b + 2);
        $end //= $b + 2;    # an opening that never closes is a token itself
        push @tokens, substr($src, $pos, $start - $pos),
            substr($src, $start, $end - $start);
        $pos = $end;
    }
    push @tokens, substr($src, $pos) if $pos < $len;
    ($src, %found_from, %found_at) = ();
    return @tokens;
}

# First index of $needle at or after $from. Searches move forward, so the
# last answer usually stands, which keeps a template full of unclosed tags
# linear.
sub _find {
    my ($needle, $from) = @_;
    my $at = $found_at{$needle};
    return $at
        if defined $at
        && $found_from{$needle} <= $from
        && ($at < 0 || $at >= $from);
    $found_from{$needle} = $from;
    return $found_at{$needle} = index $src, $needle, $from;
}

sub _space_end {
    pos($src) = shift;
    $src =~ m[\G\s*]gc;
    return pos($src);
}

# Start of the run of whitespace ending at $at, no earlier than $floor.
sub _space_start {
    my ($at, $floor) = @_;
    return $at if $at == $floor || substr($src, $at - 1, 1) !~ m[\s];

    # (?<!\s) starts the match only where a run begins, so each run is read
    # once.
    substr($src, $floor, $at - $floor) =~ m[(?<!\s)\s*\z];
    return $floor + $-[0];
}

# {% ... %} once its opening ends at $m: TagStart's trailing \s* takes all
# the whitespace, the body at least one character, and the first %} after
# that closes it. Only when there is none does \s* give one back, so that
# "{% %}" closes on the %} its whitespace ran up to.
sub _tag_end {
    my $m = shift;
    my $w = _space_end($m);
    my $k = _find('%}', $w + 1);
    if ($k >= 0) {
        return _space_end($k + 2)
            if $k > $w + 1 && substr($src, $k - 1, 1) eq '-';
        return $k + 2;
    }
    return $w + 2 if $w > $m && substr($src, $w, 2) eq '%}';
    return;
}

# {{ ... }} likewise, closed by whichever comes first: }} or whitespace and
# -}, which takes one more } and the whitespace after it.
sub _var_end {
    my $m      = shift;
    my $w      = _space_end($m);
    my $braces = _find('}}', $w + 1);
    my $dash   = _find('-}', $w + 1);

    # The -} close also reaches back over the whitespace before it, but no
    # }} can sit in that whitespace, so comparing positions is enough.
    return $braces + 2 if $braces >= 0 && ($dash < 0 || $braces < $dash);
    return _dash_close($dash) if $dash >= 0;
    if ($w > $m) {
        return _dash_close($w) if substr($src, $w, 2) eq '-}';
        return $w + 2          if substr($src, $w, 2) eq '}}';
    }
    return;
}

sub _dash_close {
    my $end = shift() + 2;
    $end++ if substr($src, $end, 1) eq '}';
    return _space_end($end);
}
1;

=pod

=encoding UTF-8

=begin stopwords

Lütke jadedPixel

=end stopwords

=head1 NAME

Template::Liquid::Utility - Utility stuff. Watch your step.

=head1 Description

It's best to just forget this package exists. It's messy but seems to work.

=head1 See Also

Liquid for Designers: http://wiki.github.com/tobi/liquid/liquid-for-designers

L<Template::Liquid|Template::Liquid/"Create your own filters">'s docs on custom
filter creation

=head1 Author

Sanko Robinson <sanko@cpan.org> - http://sankorobinson.com/

The original Liquid template system was developed by jadedPixel
(http://jadedpixel.com/) and Tobias LÃ¼tke (http://blog.leetsoft.com/).

=head1 License and Legal

Copyright (C) 2009-2022 by Sanko Robinson E<lt>sanko@cpan.orgE<gt>

This program is free software; you can redistribute it and/or modify it under
the terms of The Artistic License 2.0.  See the F<LICENSE> file included with
this distribution or http://www.perlfoundation.org/artistic_license_2_0.  For
clarification, see http://www.perlfoundation.org/artistic_2_0_notes.

When separated from the distribution, all original POD documentation is covered
by the Creative Commons Attribution-Share Alike 3.0 License.  See
http://creativecommons.org/licenses/by-sa/3.0/us/legalcode.  For clarification,
see http://creativecommons.org/licenses/by-sa/3.0/us/.

=cut
