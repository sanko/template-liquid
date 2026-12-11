use v5.40;
#
package Template::Liquid::Filters v2.0.0 {
    our %FILTERS = (
        upcase     => sub ( $val, @ ) { uc( $val // '' ) },
        downcase   => sub ( $val, @ ) { lc( $val // '' ) },
        capitalize => sub ( $val, @ ) { ucfirst( lc( $val // '' ) ) },
        strip      => sub ( $val, @ ) { ( $val // '' ) =~ s/^\s+|\s+$//gr },
        append     => sub ( $val, $s       = '', @ ) { ( $val      // '' ) . $s },
        prepend    => sub ( $val, $p       = '', @ ) { $p . ( $val // '' ) },
        default    => sub ( $val, $default = '', @ ) {
            return $default if !defined($val) || $val eq '' || $val eq false;
            return $default if ref $val eq 'ARRAY' && !@$val;
            return $val;
        },
        join => sub ( $val, $sep = ' ', @ ) {
            return '' unless defined $val && ref $val eq 'ARRAY';
            return join( $sep, @$val );
        },
        size => sub ( $val, @ ) {
            return 0 unless defined $val;
            return scalar(@$val)        if ref $val eq 'ARRAY';
            return scalar( keys %$val ) if ref $val eq 'HASH';
            return length($val);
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
