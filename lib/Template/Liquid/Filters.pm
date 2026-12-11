use v5.40;
#
package Template::Liquid::Filters v2.0.0 {
    use POSIX;
    use JSON::PP;
    use Digest::MD5  qw[md5_hex];
    use Digest::SHA  qw[sha1_hex sha256_hex];
    use MIME::Base64 qw[decode_base64 encode_base64];
    our %FILTERS = (

        # String & Text Filters
        upcase         => sub ( $val, @ ) { uc( $val // '' ) },
        downcase       => sub ( $val, @ ) { lc( $val // '' ) },
        capitalize     => sub ( $val, @ ) { ucfirst( lc( $val // '' ) ) },
        strip          => sub ( $val, @ ) { ( $val // '' ) =~ s/^\s+|\s+$//gr },
        lstrip         => sub ( $val, @ ) { ( $val // '' ) =~ s/^\s+//gr },
        rstrip         => sub ( $val, @ ) { ( $val // '' ) =~ s/\s+$//gr },
        strip_newlines => sub ( $val, @ ) { ( $val // '' ) =~ s/[\r\n]+//gr },
        newline_to_br  => sub ( $val, @ ) { ( $val // '' ) =~ s/\r?\n/<br \/>\n/gr },
        append         => sub ( $val, $s = '', @ ) { ( $val      // '' ) . $s },
        prepend        => sub ( $val, $p = '', @ ) { $p . ( $val // '' ) },
        replace        => sub ( $val, $find = '', $r = '', @ ) {
            my $s = $val // '';
            return $s if $find eq '';
            $s =~ s/\Q$find\E/$r/gr;
        },
        replace_first => sub ( $val, $find = '', $r = '', @ ) {
            my $s = $val // '';
            return $s if $find eq '';
            $s =~ s/\Q$find\E/$r/;
            return $s;
        },
        remove => sub ( $val, $find = '', @ ) {
            my $s = $val // '';
            return $s if $find eq '';
            $s =~ s/\Q$find\E//gr;
        },
        remove_first => sub ( $val, $find = '', @ ) {
            my $s = $val // '';
            return $s if $find eq '';
            $s =~ s/\Q$find\E//;
            return $s;
        },
        split => sub ( $val, $delim = ' ', @ ) {
            return [] unless defined $val;
            return [ split /\Q$delim\E/, "$val" ];
        },
        slice => sub ( $val, $offset = 0, $length = 1, @ ) {
            return undef unless defined $val;
            if ( ref $val eq 'ARRAY' ) {
                my @sliced = @$val;
                my $start  = $offset < 0 ? ( @sliced + $offset ) : $offset;
                return [] if $start < 0 || $start >= @sliced;
                my $end = $start + $length - 1;
                $end = $#sliced if $end > $#sliced;
                return [ @sliced[ $start .. $end ] ];
            }
            return substr( "$val", $offset, $length );
        },
        truncate => sub ( $val, $len = 100, $ellipsis = '...', @ ) {
            my $s = $val // '';
            return $s if length($s) <= $len;
            my $cutoff = $len - length($ellipsis);
            $cutoff = 0 if $cutoff < 0;
            return substr( $s, 0, $cutoff ) . $ellipsis;
        },
        truncatewords => sub ( $val, $count = 15, $ellipsis = '...', @ ) {
            my $s     = $val // '';
            my @words = split /\s+/, $s;
            return $s if @words <= $count;
            return join( ' ', @words[ 0 .. $count - 1 ] ) . $ellipsis;
        },

        # HTML, URL & Hashing Filters
        escape => sub ( $val, @ ) {
            my $s = $val // '';
            $s =~ s/&/&amp;/g;
            $s =~ s/</&lt;/g;
            $s =~ s/>/&gt;/g;
            $s =~ s/"/&quot;/g;
            $s =~ s/'/&#39;/g;
            return $s;
        },
        escape_once => sub ( $val, @ ) {
            my $s = $val // '';
            $s =~ s/&(?!([a-zA-Z]+|#\d+|#x[0-9a-fA-F]+);)/&amp;/g;
            $s =~ s/</&lt;/g;
            $s =~ s/>/&gt;/g;
            $s =~ s/"/&quot;/g;
            $s =~ s/'/&#39;/g;
            return $s;
        },
        strip_html => sub ( $val, @ ) {
            my $s = $val // '';
            $s =~ s/<script.*?<\/script>//gis;
            $s =~ s/<style.*?<\/style>//gis;
            $s =~ s/<!--.*?-->//gs;

            # Optional enhancement: convert block tags to a space so words don't merge
            $s =~ s/<\/(?:p|div|h[1-6]|li|tr|table)>/ /gi;
            $s =~ s/<br\s*\/?>/ /gi;

            # Strip remaining tags
            $s =~ s/<[^>]+>//gs;

            # Normalize multiple consecutive spaces to a single space
            $s =~ s/\h+/ /g;
            return $s;
        },
        url_encode => sub ( $val, @ ) {
            my $s = $val // '';
            utf8::encode($s) if utf8::is_utf8($s);
            $s =~ s/([^A-Za-z0-9\-_.~])/sprintf("%%%02X", ord($1))/eg;
            return $s;
        },
        url_decode => sub ( $val, @ ) {
            my $s = $val // '';
            $s =~ s/\+/ /g;
            $s =~ s/%([0-9a-fA-F]{2})/chr(hex($1))/eg;
            return $s;
        },
        base64_encode => sub ( $val, @ ) {
            my $enc = encode_base64( $val // '', '' );
            $enc =~ s/\s+//g;
            return $enc;
        },
        base64_decode => sub ( $val, @ ) { decode_base64( $val // '' ) },
        md5           => sub ( $val, @ ) { md5_hex( $val       // '' ) },
        sha1          => sub ( $val, @ ) { sha1_hex( $val      // '' ) },
        sha256        => sub ( $val, @ ) { sha256_hex( $val    // '' ) },

        # --- 3. Collection & Array Filters ---
        size => sub ( $val, @ ) {
            return 0 unless defined $val;
            return scalar(@$val)        if ref $val eq 'ARRAY';
            return scalar( keys %$val ) if ref $val eq 'HASH';
            return length($val);
        },
        first => sub ( $val, @ ) {
            return undef unless defined $val;
            return $val->[0] if ref $val eq 'ARRAY';
            return substr( $val, 0, 1 );
        },
        last => sub ( $val, @ ) {
            return undef unless defined $val;
            return $val->[-1] if ref $val eq 'ARRAY';
            return substr( $val, -1, 1 );
        },
        join => sub ( $val, $sep = ' ', @ ) {
            return '' unless defined $val && ref $val eq 'ARRAY';
            return join( $sep, @$val );
        },
        concat => sub ( $val, $other = [], @ ) {
            my @a = ( ref $val eq 'ARRAY' )   ? @$val   : ( $val   // () );
            my @b = ( ref $other eq 'ARRAY' ) ? @$other : ( $other // () );
            return [ @a, @b ];
        },
        reverse => sub ( $val, @ ) {
            return [] unless defined $val;
            return [ reverse @$val ] if ref $val eq 'ARRAY';
            return scalar reverse "$val";
        },
        compact => sub ( $val, @ ) {
            return [] unless defined $val && ref $val eq 'ARRAY';
            return [ grep {defined} @$val ];
        },
        uniq => sub ( $val, @ ) {
            return [] unless defined $val && ref $val eq 'ARRAY';
            my %seen;
            return [ grep { defined($_) && !$seen{$_}++ } @$val ];
        },
        map => sub ( $val, $prop = '', @ ) {
            return [] unless defined $val && ref $val eq 'ARRAY';
            return [ map { ( ref $_ eq 'HASH' && exists $_->{$prop} ) ? $_->{$prop} : undef } @$val ];
        },
        where => sub ( $val, $prop = '', $target = undef, @ ) {
            return [] unless defined $val && ref $val eq 'ARRAY';
            return [
                grep {
                    ref $_ eq 'HASH' &&
                        exists $_->{$prop} &&
                        ( defined $target ? ( "$_->{$prop}" eq "$target" ) : Template::Liquid::Utility::is_truthy( $_->{$prop} ) )
                } @$val
            ];
        },
        find => sub ( $val, $prop = '', $target = undef, @ ) {
            return undef unless defined $val && ref $val eq 'ARRAY';
            for my $item (@$val) {
                if ( ref $item eq 'HASH' && exists $item->{$prop} ) {
                    if ( defined $target ? ( "$item->{$prop}" eq "$target" ) : Template::Liquid::Utility::is_truthy( $item->{$prop} ) ) {
                        return $item;
                    }
                }
            }
            return undef;
        },
        find_index => sub ( $val, $prop = '', $target = undef, @ ) {
            return undef unless defined $val && ref $val eq 'ARRAY';
            for ( my $i = 0; $i < @$val; $i++ ) {
                my $item = $val->[$i];
                if ( ref $item eq 'HASH' && exists $item->{$prop} ) {
                    if ( defined $target ? ( "$item->{$prop}" eq "$target" ) : Template::Liquid::Utility::is_truthy( $item->{$prop} ) ) {
                        return $i;
                    }
                }
            }
            return undef;
        },
        sort => sub ( $val, $prop = undef, @ ) {
            return [] unless defined $val && ref $val eq 'ARRAY';
            if ( defined $prop ) {
                return [ sort { ( $a->{$prop} // '' ) cmp ( $b->{$prop} // '' ) } @$val ];
            }
            return [ sort { ( $a // '' ) cmp ( $b // '' ) } @$val ];
        },
        sort_natural => sub ( $val, $prop = undef, @ ) {
            return [] unless defined $val && ref $val eq 'ARRAY';
            if ( defined $prop ) {
                return [ sort { lc( $a->{$prop} // '' ) cmp lc( $b->{$prop} // '' ) } @$val ];
            }
            return [ sort { lc( $a // '' ) cmp lc( $b // '' ) } @$val ];
        },

        # Math filters
        plus       => sub ( $val, $n = 0, @ ) { ( $val // 0 ) + $n },
        minus      => sub ( $val, $n = 0, @ ) { ( $val // 0 ) - $n },
        times      => sub ( $val, $n = 1, @ ) { ( $val // 0 ) * $n },
        divided_by => sub ( $val, $n = 1, @ ) {
            return 0 if $n == 0;
            my $v = $val // 0;
            return ( $v !~ /\./ && $n !~ /\./ ) ? int( $v / $n ) : ( $v / $n );
        },
        modulo   => sub ( $val, $n   = 1, @ ) { $n == 0 ? 0 : ( ( $val // 0 ) % $n ) },
        round    => sub ( $val, $dec = 0, @ ) { sprintf( "%.*f", $dec, ( $val // 0 ) ) + 0 },
        abs      => sub ( $val, @ ) { abs( $val          // 0 ) },
        ceil     => sub ( $val, @ ) { POSIX::ceil( $val  // 0 ) },
        floor    => sub ( $val, @ ) { POSIX::floor( $val // 0 ) },
        at_least => sub ( $val, $min = 0, @ ) { ( $val // 0 ) < $min ? $min : ( $val // 0 ) },
        at_most  => sub ( $val, $max = 0, @ ) { ( $val // 0 ) > $max ? $max : ( $val // 0 ) },

        # Serialization & utility filters
        default => sub ( $val, $default = '', @ ) {
            return $default if !defined($val) || $val eq '' || $val eq false;
            return $default if ref $val eq 'ARRAY' && !@$val;
            return $val;
        },
        json => sub ( $val, @ ) {
            state $coder = JSON::PP->new->utf8->canonical->allow_nonref;
            return $coder->encode($val);
        },
        date => sub ( $val, $fmt = '%Y-%m-%d', @ ) {
            return '' unless defined $val;
            my $epoch = ( $val eq 'now' || $val eq 'today' ) ? time() : $val;
            if ( $val =~ /^(\d{4})-(\d{2})-(\d{2})(?:[ T](\d{2}):(\d{2}):(\d{2}))?/ ) {
                my ( $y, $m, $d, $h, $min, $s ) = ( $1, $2, $3, $4 // 0, $5 // 0, $6 // 0 );
                $epoch = POSIX::mktime( $s, $min, $h, $d, $m - 1, $y - 1900 );
            }
            return POSIX::strftime( $fmt, localtime($epoch) );
        }
    );
    sub register ( $class, $name, $code ) { $FILTERS{$name} = $code }

    sub apply ( $class, $name, $input, @args ) {
        return $FILTERS{$name}->( $input, @args ) if exists $FILTERS{$name};
        return $input;
    }
};
#
1;
