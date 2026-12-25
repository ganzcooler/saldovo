// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'app_license.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$AppLicenseParagraph {

 String get text;
/// Create a copy of AppLicenseParagraph
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AppLicenseParagraphCopyWith<AppLicenseParagraph> get copyWith => _$AppLicenseParagraphCopyWithImpl<AppLicenseParagraph>(this as AppLicenseParagraph, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as AppLicenseParagraph;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AppLicenseParagraph&&(identical(other.text, _this.text) || other.text == _this.text));
}


@override
int get hashCode {
  final _this = this as AppLicenseParagraph;
  return Object.hash(runtimeType,_this.text);
}

@override
String toString() {
  final _this = this as AppLicenseParagraph;
  return 'AppLicenseParagraph(text: ${_this.text})';
}


}

/// @nodoc
abstract mixin class $AppLicenseParagraphCopyWith<$Res>  {
  factory $AppLicenseParagraphCopyWith(AppLicenseParagraph value, $Res Function(AppLicenseParagraph) _then) = _$AppLicenseParagraphCopyWithImpl;
@useResult
$Res call({
 String text
});




}
/// @nodoc
class _$AppLicenseParagraphCopyWithImpl<$Res>
    implements $AppLicenseParagraphCopyWith<$Res> {
  _$AppLicenseParagraphCopyWithImpl(this._self, this._then);

  final AppLicenseParagraph _self;
  final $Res Function(AppLicenseParagraph) _then;

/// Create a copy of AppLicenseParagraph
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? text = null,}) {
  return _then(AppLicenseParagraph(
text: null == text ? _self.text : text // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [AppLicenseParagraph].
extension AppLicenseParagraphPatterns on AppLicenseParagraph {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _AppLicenseParagraph value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _AppLicenseParagraph() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _AppLicenseParagraph value)  $default,){
final _that = this;
switch (_that) {
case _AppLicenseParagraph():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _AppLicenseParagraph value)?  $default,){
final _that = this;
switch (_that) {
case _AppLicenseParagraph() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String text)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _AppLicenseParagraph() when $default != null:
return $default(_that.text);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String text)  $default,) {final _that = this;
switch (_that) {
case _AppLicenseParagraph():
return $default(_that.text);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String text)?  $default,) {final _that = this;
switch (_that) {
case _AppLicenseParagraph() when $default != null:
return $default(_that.text);case _:
  return null;

}
}

}

/// @nodoc


class _AppLicenseParagraph implements AppLicenseParagraph {
  const _AppLicenseParagraph({required this.text});
  

@override final  String text;

/// Create a copy of AppLicenseParagraph
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AppLicenseParagraphCopyWith<_AppLicenseParagraph> get copyWith => __$AppLicenseParagraphCopyWithImpl<_AppLicenseParagraph>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _AppLicenseParagraph&&(identical(other.text, text) || other.text == text));
}


@override
int get hashCode {
    return Object.hash(runtimeType,text);
}

@override
String toString() {
    return 'AppLicenseParagraph(text: $text)';
}


}

/// @nodoc
abstract mixin class _$AppLicenseParagraphCopyWith<$Res> implements $AppLicenseParagraphCopyWith<$Res> {
  factory _$AppLicenseParagraphCopyWith(_AppLicenseParagraph value, $Res Function(_AppLicenseParagraph) _then) = __$AppLicenseParagraphCopyWithImpl;
@override @useResult
$Res call({
 String text
});




}
/// @nodoc
class __$AppLicenseParagraphCopyWithImpl<$Res>
    implements _$AppLicenseParagraphCopyWith<$Res> {
  __$AppLicenseParagraphCopyWithImpl(this._self, this._then);

  final _AppLicenseParagraph _self;
  final $Res Function(_AppLicenseParagraph) _then;

/// Create a copy of AppLicenseParagraph
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? text = null,}) {
  return _then(_AppLicenseParagraph(
text: null == text ? _self.text : text // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc
mixin _$AppLicenseEntry {

 List<String> get packages; List<AppLicenseParagraph> get paragraphs;
/// Create a copy of AppLicenseEntry
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AppLicenseEntryCopyWith<AppLicenseEntry> get copyWith => _$AppLicenseEntryCopyWithImpl<AppLicenseEntry>(this as AppLicenseEntry, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as AppLicenseEntry;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AppLicenseEntry&&const DeepCollectionEquality().equals(other.packages, _this.packages)&&const DeepCollectionEquality().equals(other.paragraphs, _this.paragraphs));
}


@override
int get hashCode {
  final _this = this as AppLicenseEntry;
  return Object.hash(runtimeType,const DeepCollectionEquality().hash(_this.packages),const DeepCollectionEquality().hash(_this.paragraphs));
}

@override
String toString() {
  final _this = this as AppLicenseEntry;
  return 'AppLicenseEntry(packages: ${_this.packages}, paragraphs: ${_this.paragraphs})';
}


}

/// @nodoc
abstract mixin class $AppLicenseEntryCopyWith<$Res>  {
  factory $AppLicenseEntryCopyWith(AppLicenseEntry value, $Res Function(AppLicenseEntry) _then) = _$AppLicenseEntryCopyWithImpl;
@useResult
$Res call({
 List<String> packages, List<AppLicenseParagraph> paragraphs
});




}
/// @nodoc
class _$AppLicenseEntryCopyWithImpl<$Res>
    implements $AppLicenseEntryCopyWith<$Res> {
  _$AppLicenseEntryCopyWithImpl(this._self, this._then);

  final AppLicenseEntry _self;
  final $Res Function(AppLicenseEntry) _then;

/// Create a copy of AppLicenseEntry
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? packages = null,Object? paragraphs = null,}) {
  return _then(AppLicenseEntry(
packages: null == packages ? _self.packages : packages // ignore: cast_nullable_to_non_nullable
as List<String>,paragraphs: null == paragraphs ? _self.paragraphs : paragraphs // ignore: cast_nullable_to_non_nullable
as List<AppLicenseParagraph>,
  ));
}

}


/// Adds pattern-matching-related methods to [AppLicenseEntry].
extension AppLicenseEntryPatterns on AppLicenseEntry {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _AppLicenseEntry value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _AppLicenseEntry() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _AppLicenseEntry value)  $default,){
final _that = this;
switch (_that) {
case _AppLicenseEntry():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _AppLicenseEntry value)?  $default,){
final _that = this;
switch (_that) {
case _AppLicenseEntry() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( List<String> packages,  List<AppLicenseParagraph> paragraphs)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _AppLicenseEntry() when $default != null:
return $default(_that.packages,_that.paragraphs);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( List<String> packages,  List<AppLicenseParagraph> paragraphs)  $default,) {final _that = this;
switch (_that) {
case _AppLicenseEntry():
return $default(_that.packages,_that.paragraphs);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( List<String> packages,  List<AppLicenseParagraph> paragraphs)?  $default,) {final _that = this;
switch (_that) {
case _AppLicenseEntry() when $default != null:
return $default(_that.packages,_that.paragraphs);case _:
  return null;

}
}

}

/// @nodoc


class _AppLicenseEntry extends AppLicenseEntry {
  const _AppLicenseEntry({required  List<String> packages, required  List<AppLicenseParagraph> paragraphs}): _packages = packages,_paragraphs = paragraphs,super._();
  

 final  List<String> _packages;
@override List<String> get packages {
  if (_packages is EqualUnmodifiableListView) return _packages;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_packages);
}

 final  List<AppLicenseParagraph> _paragraphs;
@override List<AppLicenseParagraph> get paragraphs {
  if (_paragraphs is EqualUnmodifiableListView) return _paragraphs;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_paragraphs);
}


/// Create a copy of AppLicenseEntry
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AppLicenseEntryCopyWith<_AppLicenseEntry> get copyWith => __$AppLicenseEntryCopyWithImpl<_AppLicenseEntry>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _AppLicenseEntry&&const DeepCollectionEquality().equals(other.packages, _packages)&&const DeepCollectionEquality().equals(other.paragraphs, _paragraphs));
}


@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_packages),const DeepCollectionEquality().hash(_paragraphs));
}

@override
String toString() {
    return 'AppLicenseEntry(packages: $packages, paragraphs: $paragraphs)';
}


}

/// @nodoc
abstract mixin class _$AppLicenseEntryCopyWith<$Res> implements $AppLicenseEntryCopyWith<$Res> {
  factory _$AppLicenseEntryCopyWith(_AppLicenseEntry value, $Res Function(_AppLicenseEntry) _then) = __$AppLicenseEntryCopyWithImpl;
@override @useResult
$Res call({
 List<String> packages, List<AppLicenseParagraph> paragraphs
});




}
/// @nodoc
class __$AppLicenseEntryCopyWithImpl<$Res>
    implements _$AppLicenseEntryCopyWith<$Res> {
  __$AppLicenseEntryCopyWithImpl(this._self, this._then);

  final _AppLicenseEntry _self;
  final $Res Function(_AppLicenseEntry) _then;

/// Create a copy of AppLicenseEntry
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? packages = null,Object? paragraphs = null,}) {
  return _then(_AppLicenseEntry(
packages: null == packages ? _self._packages : packages // ignore: cast_nullable_to_non_nullable
as List<String>,paragraphs: null == paragraphs ? _self._paragraphs : paragraphs // ignore: cast_nullable_to_non_nullable
as List<AppLicenseParagraph>,
  ));
}


}

// dart format on
