@extends('admin.layout.page-app')
@section('page_title', 'TV Card Tags')
@section('tab_title', 'TV Card Tags')
@section('content')
@include('admin.layout.sidebar')
<div class="right-content">@include('admin.layout.header')<div class="body-content">
<h1>TV Card Tags</h1>
<p>Only the focused card can show a tag, and only one tag can appear. Ratings use a gold accent. Automatic VJ and Series labels are retired.</p>
<p>Priority: content overrides section, section overrides screen, screen overrides default. Each saved rule replaces the broader rule. Inherit removes this override. IDs are the existing IDs in your content and section edit pages.</p>
@if(session('tag_status'))<div class="alert alert-success">{{ session('tag_status') }}</div>@endif
@if($errors->any())<div class="alert alert-danger">{{ $errors->first() }}</div>@endif
<form method="get"><label>Audience <select name="audience"><option value="adult" @selected($audience==='adult')>Adult</option><option value="kids" @selected($audience==='kids')>Kids</option></select></label> <button>Load audience</button></form>
<form method="post" action="{{ route('admin.tvtags.update') }}" id="tag-form">
@csrf
<input type="hidden" name="audience" value="{{ $audience }}"><input type="hidden" name="etag" value="{{ $etag }}">
<label>Scope <select id="kind"><option value="default">All cards (default)</option value="screen">Screen</option><option value="section">Section</option><option value="content.movie">Movie</option><option value="content.series">Series</option><option value="content.episode">Episode</option></select></label>
<label>Screen <select id="screen">@foreach(['home','catalogue','search_results','episodes','cast','watchlist','store','details'] as $screen)<option>{{ $screen }}</option>@endforeach</select></label>
<label>Content / section ID <input id="identity" type="number" min="1"></label>
<label>Binding <input id="scope" name="scope" value="default" readonly></label><button type="button" id="load">Load saved rule</button><br>
<label><input name="enabled" type="checkbox" value="1" checked> Show when focused</label><br>
<label>Tag <select name="source" id="source"><option value="rating">Rating (gold)</option><option value="custom">Custom text</option><option value="quality">Verified quality</option><option value="language">Language</option><option value="none">No tag</option></select></label>
<label>Custom label <input name="label" id="label" maxlength="40"></label><br>
<label>Corner <select name="anchor" id="anchor">@foreach(['topRight','topLeft','bottomRight','bottomLeft'] as $corner)<option>{{ $corner }}</option>@endforeach</select></label>
<label>Horizontal inset <input type="number" name="inset_x" id="inset_x" min="6" max="48" value="10"></label>
<label>Vertical inset <input type="number" name="inset_y" id="inset_y" min="6" max="48" value="10"></label>
<label>Font size <input type="number" name="font_size" id="font_size" min="9" max="18" value="11"></label><br>
<button name="action" value="save" class="btn btn-primary">Save this rule</button> <button name="action" value="inherit" class="btn btn-secondary">Inherit broader rule</button>
</form>
<h2>Saved overrides</h2><ul>@forelse($rules as $scope=>$rule)<li>{{ $scope }}: {{ ($rule['enabled']??true)?($rule['source']??'rating'):'hidden' }} {{ $rule['label']??'' }} · {{ $rule['anchor']??'topRight' }}</li>@empty<li>Default: focused rating at top right.</li>@endforelse</ul>
<p>Insets are logical TV pixels. Keep bottom tags above the Continue Watching progress strip. Changes apply separately to this site's adult/kids TV app, after reopening the app. Phone and web layouts are unaffected.</p>
</div></div>
<script>
const rules=@json($rules);const by=id=>document.getElementById(id);
function binding(){const k=by('kind').value;by('scope').value=k==='default'?'default':k+'.'+(k==='screen'?by('screen').value:by('identity').value);}
for(const id of ['kind','screen','identity'])by(id).addEventListener('change',binding);
by('load').addEventListener('click',()=>{binding();const r=rules[by('scope').value]||{};for(const [k,v]of Object.entries({source:'rating',label:'',anchor:'topRight',inset_x:10,inset_y:10,font_size:11}))by(k).value=r[k]??v;document.querySelector('[name="enabled"]').checked=r.enabled??true;});
</script>
@endsection
