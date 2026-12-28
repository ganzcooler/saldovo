// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'app_lock_settings.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$AppLockSettings {

 bool get enabled; AppLockTimeout get timeout;
/// Create a copy of AppLockSettings
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AppLockSettingsCopyWith<AppLockSettings> get copyWith => _$AppLockSettingsCopyWithImpl<AppLockSettings>(this as AppLockSettings, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as AppLockSettings;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AppLockSettings&&(identical(other.enabled, _this.enabled) || other.enabled == _this.enabled)&&(identical(other.timeout, _this.timeout) || other.timeout == _this.timeout));
}


@override
int get hashCode {
  final _this = this as AppLockSettings;
  return Object.hash(runtimeType,_this.enabled,_this.timeout);
}

@override
String toString() {
  final _this = this as AppLockSettings;
  return 'AppLockSettings(enabled: ${_this.enabled}, timeout: ${_this.timeout})';
}


}

/// @nodoc
abstract mixin class $AppLockSettingsCopyWith<$Res>  {
  factory $AppLockSettingsCopyWith(AppLockSettings value, $Res Function(AppLockSettings) _then) = _$AppLockSettingsCopyWithImpl;
@useResult
$Res call({
 bool enabled, AppLockTimeout timeout
});




}
/// @nodoc
class _$AppLockSettingsCopyWithImpl<$Res>
    implements $AppLockSettingsCopyWith<$Res> {
  _$AppLockSettingsCopyWithImpl(this._self, this._then);

  final AppLockSettings _self;
  final $Res Function(AppLockSettings) _then;

/// Create a copy of AppLockSettings
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? enabled = null,Object? timeout = null,}) {
  return _then(AppLockSettings(
enabled: null == enabled ? _self.enabled : enabled // ignore: cast_nullable_to_non_nullable
as bool,timeout: null == timeout ? _self.timeout : timeout // ignore: cast_nullable_to_non_nullable
as AppLockTimeout,
  ));
}

}


/// Adds pattern-matching-related methods to [AppLockSettings].
extension AppLockSettingsPatterns on AppLockSettings {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _AppLockSettings value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _AppLockSettings() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _AppLockSettings value)  $default,){
final _that = this;
switch (_that) {
case _AppLockSettings():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _AppLockSettings value)?  $default,){
final _that = this;
switch (_that) {
case _AppLockSettings() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( bool enabled,  AppLockTimeout timeout)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _AppLockSettings() when $default != null:
return $default(_that.enabled,_that.timeout);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( bool enabled,  AppLockTimeout timeout)  $default,) {final _that = this;
switch (_that) {
case _AppLockSettings():
return $default(_that.enabled,_that.timeout);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( bool enabled,  AppLockTimeout timeout)?  $default,) {final _that = this;
switch (_that) {
case _AppLockSettings() when $default != null:
return $default(_that.enabled,_that.timeout);case _:
  return null;

}
}

}

/// @nodoc


class _AppLockSettings implements AppLockSettings {
  const _AppLockSettings({this.enabled = false, this.timeout = AppLockTimeout.defaultTimeout});
  

@override@JsonKey() final  bool enabled;
@override@JsonKey() final  AppLockTimeout timeout;

/// Create a copy of AppLockSettings
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AppLockSettingsCopyWith<_AppLockSettings> get copyWith => __$AppLockSettingsCopyWithImpl<_AppLockSettings>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _AppLockSettings&&(identical(other.enabled, enabled) || other.enabled == enabled)&&(identical(other.timeout, timeout) || other.timeout == timeout));
}


@override
int get hashCode {
    return Object.hash(runtimeType,enabled,timeout);
}

@override
String toString() {
    return 'AppLockSettings(enabled: $enabled, timeout: $timeout)';
}


}

/// @nodoc
abstract mixin class _$AppLockSettingsCopyWith<$Res> implements $AppLockSettingsCopyWith<$Res> {
  factory _$AppLockSettingsCopyWith(_AppLockSettings value, $Res Function(_AppLockSettings) _then) = __$AppLockSettingsCopyWithImpl;
@override @useResult
$Res call({
 bool enabled, AppLockTimeout timeout
});




}
/// @nodoc
class __$AppLockSettingsCopyWithImpl<$Res>
    implements _$AppLockSettingsCopyWith<$Res> {
  __$AppLockSettingsCopyWithImpl(this._self, this._then);

  final _AppLockSettings _self;
  final $Res Function(_AppLockSettings) _then;

/// Create a copy of AppLockSettings
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? enabled = null,Object? timeout = null,}) {
  return _then(_AppLockSettings(
enabled: null == enabled ? _self.enabled : enabled // ignore: cast_nullable_to_non_nullable
as bool,timeout: null == timeout ? _self.timeout : timeout // ignore: cast_nullable_to_non_nullable
as AppLockTimeout,
  ));
}


}

// dart format on
