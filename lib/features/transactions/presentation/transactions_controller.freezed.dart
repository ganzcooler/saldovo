// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'transactions_controller.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$TransactionsState {

 TransactionListFilter get filter; String get searchText; String get appliedSearch; bool get searchDebouncing; bool get searchLoading; List<Transaction> get items; Map<String, Map<String, int>> get balancesByTransaction; TransactionCursor? get cursor; bool get hasMore; int get pagesLoaded; bool get loadingInitial; bool get loadingMore; bool get reloading; Object? get listError; Object? get loadMoreError;
/// Create a copy of TransactionsState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$TransactionsStateCopyWith<TransactionsState> get copyWith => _$TransactionsStateCopyWithImpl<TransactionsState>(this as TransactionsState, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as TransactionsState;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is TransactionsState&&(identical(other.filter, _this.filter) || other.filter == _this.filter)&&(identical(other.searchText, _this.searchText) || other.searchText == _this.searchText)&&(identical(other.appliedSearch, _this.appliedSearch) || other.appliedSearch == _this.appliedSearch)&&(identical(other.searchDebouncing, _this.searchDebouncing) || other.searchDebouncing == _this.searchDebouncing)&&(identical(other.searchLoading, _this.searchLoading) || other.searchLoading == _this.searchLoading)&&const DeepCollectionEquality().equals(other.items, _this.items)&&const DeepCollectionEquality().equals(other.balancesByTransaction, _this.balancesByTransaction)&&(identical(other.cursor, _this.cursor) || other.cursor == _this.cursor)&&(identical(other.hasMore, _this.hasMore) || other.hasMore == _this.hasMore)&&(identical(other.pagesLoaded, _this.pagesLoaded) || other.pagesLoaded == _this.pagesLoaded)&&(identical(other.loadingInitial, _this.loadingInitial) || other.loadingInitial == _this.loadingInitial)&&(identical(other.loadingMore, _this.loadingMore) || other.loadingMore == _this.loadingMore)&&(identical(other.reloading, _this.reloading) || other.reloading == _this.reloading)&&const DeepCollectionEquality().equals(other.listError, _this.listError)&&const DeepCollectionEquality().equals(other.loadMoreError, _this.loadMoreError));
}


@override
int get hashCode {
  final _this = this as TransactionsState;
  return Object.hash(runtimeType,_this.filter,_this.searchText,_this.appliedSearch,_this.searchDebouncing,_this.searchLoading,const DeepCollectionEquality().hash(_this.items),const DeepCollectionEquality().hash(_this.balancesByTransaction),_this.cursor,_this.hasMore,_this.pagesLoaded,_this.loadingInitial,_this.loadingMore,_this.reloading,const DeepCollectionEquality().hash(_this.listError),const DeepCollectionEquality().hash(_this.loadMoreError));
}

@override
String toString() {
  final _this = this as TransactionsState;
  return 'TransactionsState(filter: ${_this.filter}, searchText: ${_this.searchText}, appliedSearch: ${_this.appliedSearch}, searchDebouncing: ${_this.searchDebouncing}, searchLoading: ${_this.searchLoading}, items: ${_this.items}, balancesByTransaction: ${_this.balancesByTransaction}, cursor: ${_this.cursor}, hasMore: ${_this.hasMore}, pagesLoaded: ${_this.pagesLoaded}, loadingInitial: ${_this.loadingInitial}, loadingMore: ${_this.loadingMore}, reloading: ${_this.reloading}, listError: ${_this.listError}, loadMoreError: ${_this.loadMoreError})';
}


}

/// @nodoc
abstract mixin class $TransactionsStateCopyWith<$Res>  {
  factory $TransactionsStateCopyWith(TransactionsState value, $Res Function(TransactionsState) _then) = _$TransactionsStateCopyWithImpl;
@useResult
$Res call({
 TransactionListFilter filter, String searchText, String appliedSearch, bool searchDebouncing, bool searchLoading, List<Transaction> items, Map<String, Map<String, int>> balancesByTransaction, TransactionCursor? cursor, bool hasMore, int pagesLoaded, bool loadingInitial, bool loadingMore, bool reloading, Object? listError, Object? loadMoreError
});




}
/// @nodoc
class _$TransactionsStateCopyWithImpl<$Res>
    implements $TransactionsStateCopyWith<$Res> {
  _$TransactionsStateCopyWithImpl(this._self, this._then);

  final TransactionsState _self;
  final $Res Function(TransactionsState) _then;

/// Create a copy of TransactionsState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? filter = null,Object? searchText = null,Object? appliedSearch = null,Object? searchDebouncing = null,Object? searchLoading = null,Object? items = null,Object? balancesByTransaction = null,Object? cursor = freezed,Object? hasMore = null,Object? pagesLoaded = null,Object? loadingInitial = null,Object? loadingMore = null,Object? reloading = null,Object? listError = freezed,Object? loadMoreError = freezed,}) {
  return _then(TransactionsState(
filter: null == filter ? _self.filter : filter // ignore: cast_nullable_to_non_nullable
as TransactionListFilter,searchText: null == searchText ? _self.searchText : searchText // ignore: cast_nullable_to_non_nullable
as String,appliedSearch: null == appliedSearch ? _self.appliedSearch : appliedSearch // ignore: cast_nullable_to_non_nullable
as String,searchDebouncing: null == searchDebouncing ? _self.searchDebouncing : searchDebouncing // ignore: cast_nullable_to_non_nullable
as bool,searchLoading: null == searchLoading ? _self.searchLoading : searchLoading // ignore: cast_nullable_to_non_nullable
as bool,items: null == items ? _self.items : items // ignore: cast_nullable_to_non_nullable
as List<Transaction>,balancesByTransaction: null == balancesByTransaction ? _self.balancesByTransaction : balancesByTransaction // ignore: cast_nullable_to_non_nullable
as Map<String, Map<String, int>>,cursor: freezed == cursor ? _self.cursor : cursor // ignore: cast_nullable_to_non_nullable
as TransactionCursor?,hasMore: null == hasMore ? _self.hasMore : hasMore // ignore: cast_nullable_to_non_nullable
as bool,pagesLoaded: null == pagesLoaded ? _self.pagesLoaded : pagesLoaded // ignore: cast_nullable_to_non_nullable
as int,loadingInitial: null == loadingInitial ? _self.loadingInitial : loadingInitial // ignore: cast_nullable_to_non_nullable
as bool,loadingMore: null == loadingMore ? _self.loadingMore : loadingMore // ignore: cast_nullable_to_non_nullable
as bool,reloading: null == reloading ? _self.reloading : reloading // ignore: cast_nullable_to_non_nullable
as bool,listError: freezed == listError ? _self.listError : listError ,loadMoreError: freezed == loadMoreError ? _self.loadMoreError : loadMoreError ,
  ));
}

}


/// Adds pattern-matching-related methods to [TransactionsState].
extension TransactionsStatePatterns on TransactionsState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _TransactionsState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _TransactionsState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _TransactionsState value)  $default,){
final _that = this;
switch (_that) {
case _TransactionsState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _TransactionsState value)?  $default,){
final _that = this;
switch (_that) {
case _TransactionsState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( TransactionListFilter filter,  String searchText,  String appliedSearch,  bool searchDebouncing,  bool searchLoading,  List<Transaction> items,  Map<String, Map<String, int>> balancesByTransaction,  TransactionCursor? cursor,  bool hasMore,  int pagesLoaded,  bool loadingInitial,  bool loadingMore,  bool reloading,  Object? listError,  Object? loadMoreError)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _TransactionsState() when $default != null:
return $default(_that.filter,_that.searchText,_that.appliedSearch,_that.searchDebouncing,_that.searchLoading,_that.items,_that.balancesByTransaction,_that.cursor,_that.hasMore,_that.pagesLoaded,_that.loadingInitial,_that.loadingMore,_that.reloading,_that.listError,_that.loadMoreError);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( TransactionListFilter filter,  String searchText,  String appliedSearch,  bool searchDebouncing,  bool searchLoading,  List<Transaction> items,  Map<String, Map<String, int>> balancesByTransaction,  TransactionCursor? cursor,  bool hasMore,  int pagesLoaded,  bool loadingInitial,  bool loadingMore,  bool reloading,  Object? listError,  Object? loadMoreError)  $default,) {final _that = this;
switch (_that) {
case _TransactionsState():
return $default(_that.filter,_that.searchText,_that.appliedSearch,_that.searchDebouncing,_that.searchLoading,_that.items,_that.balancesByTransaction,_that.cursor,_that.hasMore,_that.pagesLoaded,_that.loadingInitial,_that.loadingMore,_that.reloading,_that.listError,_that.loadMoreError);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( TransactionListFilter filter,  String searchText,  String appliedSearch,  bool searchDebouncing,  bool searchLoading,  List<Transaction> items,  Map<String, Map<String, int>> balancesByTransaction,  TransactionCursor? cursor,  bool hasMore,  int pagesLoaded,  bool loadingInitial,  bool loadingMore,  bool reloading,  Object? listError,  Object? loadMoreError)?  $default,) {final _that = this;
switch (_that) {
case _TransactionsState() when $default != null:
return $default(_that.filter,_that.searchText,_that.appliedSearch,_that.searchDebouncing,_that.searchLoading,_that.items,_that.balancesByTransaction,_that.cursor,_that.hasMore,_that.pagesLoaded,_that.loadingInitial,_that.loadingMore,_that.reloading,_that.listError,_that.loadMoreError);case _:
  return null;

}
}

}

/// @nodoc


class _TransactionsState implements TransactionsState {
  const _TransactionsState({this.filter = const TransactionListFilter(), this.searchText = '', this.appliedSearch = '', this.searchDebouncing = false, this.searchLoading = false,  List<Transaction> items = const <Transaction>[],  Map<String, Map<String, int>> balancesByTransaction = const <String, Map<String, int>>{}, this.cursor, this.hasMore = false, this.pagesLoaded = 0, this.loadingInitial = true, this.loadingMore = false, this.reloading = false, this.listError, this.loadMoreError}): _items = items,_balancesByTransaction = balancesByTransaction;
  

@override@JsonKey() final  TransactionListFilter filter;
@override@JsonKey() final  String searchText;
@override@JsonKey() final  String appliedSearch;
@override@JsonKey() final  bool searchDebouncing;
@override@JsonKey() final  bool searchLoading;
 final  List<Transaction> _items;
@override@JsonKey() List<Transaction> get items {
  if (_items is EqualUnmodifiableListView) return _items;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_items);
}

 final  Map<String, Map<String, int>> _balancesByTransaction;
@override@JsonKey() Map<String, Map<String, int>> get balancesByTransaction {
  if (_balancesByTransaction is EqualUnmodifiableMapView) return _balancesByTransaction;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_balancesByTransaction);
}

@override final  TransactionCursor? cursor;
@override@JsonKey() final  bool hasMore;
@override@JsonKey() final  int pagesLoaded;
@override@JsonKey() final  bool loadingInitial;
@override@JsonKey() final  bool loadingMore;
@override@JsonKey() final  bool reloading;
@override final  Object? listError;
@override final  Object? loadMoreError;

/// Create a copy of TransactionsState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$TransactionsStateCopyWith<_TransactionsState> get copyWith => __$TransactionsStateCopyWithImpl<_TransactionsState>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _TransactionsState&&(identical(other.filter, filter) || other.filter == filter)&&(identical(other.searchText, searchText) || other.searchText == searchText)&&(identical(other.appliedSearch, appliedSearch) || other.appliedSearch == appliedSearch)&&(identical(other.searchDebouncing, searchDebouncing) || other.searchDebouncing == searchDebouncing)&&(identical(other.searchLoading, searchLoading) || other.searchLoading == searchLoading)&&const DeepCollectionEquality().equals(other.items, _items)&&const DeepCollectionEquality().equals(other.balancesByTransaction, _balancesByTransaction)&&(identical(other.cursor, cursor) || other.cursor == cursor)&&(identical(other.hasMore, hasMore) || other.hasMore == hasMore)&&(identical(other.pagesLoaded, pagesLoaded) || other.pagesLoaded == pagesLoaded)&&(identical(other.loadingInitial, loadingInitial) || other.loadingInitial == loadingInitial)&&(identical(other.loadingMore, loadingMore) || other.loadingMore == loadingMore)&&(identical(other.reloading, reloading) || other.reloading == reloading)&&const DeepCollectionEquality().equals(other.listError, listError)&&const DeepCollectionEquality().equals(other.loadMoreError, loadMoreError));
}


@override
int get hashCode {
    return Object.hash(runtimeType,filter,searchText,appliedSearch,searchDebouncing,searchLoading,const DeepCollectionEquality().hash(_items),const DeepCollectionEquality().hash(_balancesByTransaction),cursor,hasMore,pagesLoaded,loadingInitial,loadingMore,reloading,const DeepCollectionEquality().hash(listError),const DeepCollectionEquality().hash(loadMoreError));
}

@override
String toString() {
    return 'TransactionsState(filter: $filter, searchText: $searchText, appliedSearch: $appliedSearch, searchDebouncing: $searchDebouncing, searchLoading: $searchLoading, items: $items, balancesByTransaction: $balancesByTransaction, cursor: $cursor, hasMore: $hasMore, pagesLoaded: $pagesLoaded, loadingInitial: $loadingInitial, loadingMore: $loadingMore, reloading: $reloading, listError: $listError, loadMoreError: $loadMoreError)';
}


}

/// @nodoc
abstract mixin class _$TransactionsStateCopyWith<$Res> implements $TransactionsStateCopyWith<$Res> {
  factory _$TransactionsStateCopyWith(_TransactionsState value, $Res Function(_TransactionsState) _then) = __$TransactionsStateCopyWithImpl;
@override @useResult
$Res call({
 TransactionListFilter filter, String searchText, String appliedSearch, bool searchDebouncing, bool searchLoading, List<Transaction> items, Map<String, Map<String, int>> balancesByTransaction, TransactionCursor? cursor, bool hasMore, int pagesLoaded, bool loadingInitial, bool loadingMore, bool reloading, Object? listError, Object? loadMoreError
});




}
/// @nodoc
class __$TransactionsStateCopyWithImpl<$Res>
    implements _$TransactionsStateCopyWith<$Res> {
  __$TransactionsStateCopyWithImpl(this._self, this._then);

  final _TransactionsState _self;
  final $Res Function(_TransactionsState) _then;

/// Create a copy of TransactionsState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? filter = null,Object? searchText = null,Object? appliedSearch = null,Object? searchDebouncing = null,Object? searchLoading = null,Object? items = null,Object? balancesByTransaction = null,Object? cursor = freezed,Object? hasMore = null,Object? pagesLoaded = null,Object? loadingInitial = null,Object? loadingMore = null,Object? reloading = null,Object? listError = freezed,Object? loadMoreError = freezed,}) {
  return _then(_TransactionsState(
filter: null == filter ? _self.filter : filter // ignore: cast_nullable_to_non_nullable
as TransactionListFilter,searchText: null == searchText ? _self.searchText : searchText // ignore: cast_nullable_to_non_nullable
as String,appliedSearch: null == appliedSearch ? _self.appliedSearch : appliedSearch // ignore: cast_nullable_to_non_nullable
as String,searchDebouncing: null == searchDebouncing ? _self.searchDebouncing : searchDebouncing // ignore: cast_nullable_to_non_nullable
as bool,searchLoading: null == searchLoading ? _self.searchLoading : searchLoading // ignore: cast_nullable_to_non_nullable
as bool,items: null == items ? _self._items : items // ignore: cast_nullable_to_non_nullable
as List<Transaction>,balancesByTransaction: null == balancesByTransaction ? _self._balancesByTransaction : balancesByTransaction // ignore: cast_nullable_to_non_nullable
as Map<String, Map<String, int>>,cursor: freezed == cursor ? _self.cursor : cursor // ignore: cast_nullable_to_non_nullable
as TransactionCursor?,hasMore: null == hasMore ? _self.hasMore : hasMore // ignore: cast_nullable_to_non_nullable
as bool,pagesLoaded: null == pagesLoaded ? _self.pagesLoaded : pagesLoaded // ignore: cast_nullable_to_non_nullable
as int,loadingInitial: null == loadingInitial ? _self.loadingInitial : loadingInitial // ignore: cast_nullable_to_non_nullable
as bool,loadingMore: null == loadingMore ? _self.loadingMore : loadingMore // ignore: cast_nullable_to_non_nullable
as bool,reloading: null == reloading ? _self.reloading : reloading // ignore: cast_nullable_to_non_nullable
as bool,listError: freezed == listError ? _self.listError : listError ,loadMoreError: freezed == loadMoreError ? _self.loadMoreError : loadMoreError ,
  ));
}


}

// dart format on
