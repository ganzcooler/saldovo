// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'default_categories.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$DefaultCategoryTemplate {

 String get name; String get icon;
/// Create a copy of DefaultCategoryTemplate
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$DefaultCategoryTemplateCopyWith<DefaultCategoryTemplate> get copyWith => _$DefaultCategoryTemplateCopyWithImpl<DefaultCategoryTemplate>(this as DefaultCategoryTemplate, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as DefaultCategoryTemplate;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is DefaultCategoryTemplate&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.icon, _this.icon) || other.icon == _this.icon));
}


@override
int get hashCode {
  final _this = this as DefaultCategoryTemplate;
  return Object.hash(runtimeType,_this.name,_this.icon);
}

@override
String toString() {
  final _this = this as DefaultCategoryTemplate;
  return 'DefaultCategoryTemplate(name: ${_this.name}, icon: ${_this.icon})';
}


}

/// @nodoc
abstract mixin class $DefaultCategoryTemplateCopyWith<$Res>  {
  factory $DefaultCategoryTemplateCopyWith(DefaultCategoryTemplate value, $Res Function(DefaultCategoryTemplate) _then) = _$DefaultCategoryTemplateCopyWithImpl;
@useResult
$Res call({
 String name, String icon
});




}
/// @nodoc
class _$DefaultCategoryTemplateCopyWithImpl<$Res>
    implements $DefaultCategoryTemplateCopyWith<$Res> {
  _$DefaultCategoryTemplateCopyWithImpl(this._self, this._then);

  final DefaultCategoryTemplate _self;
  final $Res Function(DefaultCategoryTemplate) _then;

/// Create a copy of DefaultCategoryTemplate
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? name = null,Object? icon = null,}) {
  return _then(DefaultCategoryTemplate(
name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,icon: null == icon ? _self.icon : icon // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [DefaultCategoryTemplate].
extension DefaultCategoryTemplatePatterns on DefaultCategoryTemplate {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _DefaultCategoryTemplate value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _DefaultCategoryTemplate() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _DefaultCategoryTemplate value)  $default,){
final _that = this;
switch (_that) {
case _DefaultCategoryTemplate():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _DefaultCategoryTemplate value)?  $default,){
final _that = this;
switch (_that) {
case _DefaultCategoryTemplate() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String name,  String icon)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _DefaultCategoryTemplate() when $default != null:
return $default(_that.name,_that.icon);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String name,  String icon)  $default,) {final _that = this;
switch (_that) {
case _DefaultCategoryTemplate():
return $default(_that.name,_that.icon);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String name,  String icon)?  $default,) {final _that = this;
switch (_that) {
case _DefaultCategoryTemplate() when $default != null:
return $default(_that.name,_that.icon);case _:
  return null;

}
}

}

/// @nodoc


class _DefaultCategoryTemplate implements DefaultCategoryTemplate {
  const _DefaultCategoryTemplate({required this.name, required this.icon});
  

@override final  String name;
@override final  String icon;

/// Create a copy of DefaultCategoryTemplate
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$DefaultCategoryTemplateCopyWith<_DefaultCategoryTemplate> get copyWith => __$DefaultCategoryTemplateCopyWithImpl<_DefaultCategoryTemplate>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _DefaultCategoryTemplate&&(identical(other.name, name) || other.name == name)&&(identical(other.icon, icon) || other.icon == icon));
}


@override
int get hashCode {
    return Object.hash(runtimeType,name,icon);
}

@override
String toString() {
    return 'DefaultCategoryTemplate(name: $name, icon: $icon)';
}


}

/// @nodoc
abstract mixin class _$DefaultCategoryTemplateCopyWith<$Res> implements $DefaultCategoryTemplateCopyWith<$Res> {
  factory _$DefaultCategoryTemplateCopyWith(_DefaultCategoryTemplate value, $Res Function(_DefaultCategoryTemplate) _then) = __$DefaultCategoryTemplateCopyWithImpl;
@override @useResult
$Res call({
 String name, String icon
});




}
/// @nodoc
class __$DefaultCategoryTemplateCopyWithImpl<$Res>
    implements _$DefaultCategoryTemplateCopyWith<$Res> {
  __$DefaultCategoryTemplateCopyWithImpl(this._self, this._then);

  final _DefaultCategoryTemplate _self;
  final $Res Function(_DefaultCategoryTemplate) _then;

/// Create a copy of DefaultCategoryTemplate
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? name = null,Object? icon = null,}) {
  return _then(_DefaultCategoryTemplate(
name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,icon: null == icon ? _self.icon : icon // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

// dart format on
