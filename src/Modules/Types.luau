-- Imports
local InstanceTypeMap = require(script.Parent.InstanceTypeMap)

-- Primitives
export type Connection = {
	Connected : boolean,
	Disconnect : (self : Connection) -> (),
}

export type BaseState<T> = {
	Get : (self : BaseState<T>) -> T,
	Bind : (self : BaseState<T>, object : Instance, propertyName : string) -> BaseState<T>,
	OnAttached : (self : BaseState<T>, callback : (attachedInstance : Instance) -> ()) -> Connection,
	Destroy : (self : BaseState<T>) -> (),
}

export type Child = Instance | BaseState<any> | {[unknown] : Child}

-- Alias to allow usage in UDTF
type IndexOf<T, U> = index<T, U>

type Classes = InstanceTypeMap.Classes
type ClassNames = string | InstanceTypeMap.ClassNames
type InstanceAlias = Instance

type AncestorClasses = InstanceTypeMap.AncestorClasses

-- The properties New accepts for each class, precomputed by generate-instance-map (see InstanceTypeMap.luau's
-- header). Each property's type is wrapped as `T | {Get: (any) -> any} | (...any) -> (...any)`.
-- Don't reference this from a type function: it'd be serialized on every call, which is slow.
type Properties = InstanceTypeMap.Properties

-- Selects the class's entry in Properties: the class name itself, the nearest known class an Instance type
-- inherits from when hydrating, and Instance otherwise
type function GetNewPropertiesKey(class : type) : (type)
	const Tag = class.tag
	if Tag == "singleton" then
		if pcall(IndexOf, Classes, class) then
			return class
		end
	elseif Tag == "extern" then
		local Node = class
		while Node do
			for _, classMap in {Classes, AncestorClasses} do
				for key, entry in classMap:properties() do
					if entry.read == Node then
						return key
					end
				end
			end

			Node = Node:readparent()
		end
	end

	return types.singleton("Instance")
end

type function ResolveNewClass(class : type) : (type)
	const Tag = class.tag
	if Tag == "intersection" then
		-- Newer Luau (seen on 0.746/0.747, not 0.740) can run this while T is still being inferred, apparently with the
		-- class parameter's intersection. Answering with a fallback then stops the properties table literal from being
		-- checked against NewProperties<T>. Since Luau 0.744 a missing optional property no longer passes width subtyping,
		-- so `New(Class, {})` fails. Erroring makes the solver retry once T is solved.
		for _, component in class:components() do
			if component.tag == "extern" then
				return component
			elseif component.tag == "singleton" then
				const IsRegistered, ClassType = pcall(IndexOf, Classes, component)
				if IsRegistered then
					return ClassType
				end
			end
		end

		error("the class isn't resolved yet")
	elseif Tag == "extern" then
		return class
	elseif Tag == "singleton" then
		const IsRegistered, ClassType = pcall(IndexOf, Classes, class)
		if IsRegistered then
			return ClassType
		end

		print(`{class} isn't a registered class and can't be checked.\nAnnotate the class type to silence.`)
		return InstanceAlias
	elseif Tag == "string" then
		print(`Can't resolve class from string primitive, consider annotating the class.\nAnnotate as \`any\` to silence.`)
		return InstanceAlias
	elseif Tag == "any" then
		return InstanceAlias
	else
		--print(`Can't resolve class from {Tag}type.`)
		return InstanceAlias
	end
end

-- Works around an issue where the typesolver locks up with "Code is too complex to typecheck!" when hydrating Instances
-- by inhibiting ClassNames.
-- Known class names return themselves: checking them against the full union is slow, and the union only helps
-- autocomplete while the name is incomplete.
type function InhibitClassNames(userClass : type) : (type)
	if userClass.tag == "extern" then
		return types.unknown
	elseif userClass.tag == "singleton" and pcall(IndexOf, Classes, userClass) then
		return userClass
	else
		return ClassNames
	end
end

-- A single index keeps type errors pointing at the property, with its expected type
type NewProperties<T> = IndexOf<Properties, GetNewPropertiesKey<T>>

export type NewConstructor = <T>(class : T & (InhibitClassNames<T> | "" | Instance), properties : NewProperties<T>) -> (ResolveNewClass<T>)

export type StyleRule = {
	Selector : string,
	Properties : {[any] : any},
}

export type StyleSheetInstance = {
	Style : (self : StyleSheetInstance, selector : string) -> ({[any] : any}) -> (),
	Apply : (self : StyleSheetInstance, root : Instance) -> (),
	Unapply : (self : StyleSheetInstance, root : Instance) -> (),
	Destroy : (self : StyleSheetInstance) -> (),
} & typeof(setmetatable({}, {__call = function() end}))

export type StyleSheetGroup = typeof(setmetatable({}, {__call = function() end}))


-- States
export type ValueInstance<T> = {
	Set : (self : ValueInstance<T>, newValue : T) -> (),
	TableInsert : (self : ValueInstance<T>, insertedValue : any, path : {any}?) -> (),
	TableRemove : (self : ValueInstance<T>, removedValueIndex : number, path : {any}?) -> (),
	TableSet : (self : ValueInstance<T>, newTargetValue : any, path : {any}?) -> (),
} & BaseState<T>

export type ComputedInstance<T> = {} & BaseState<T>

export type ResourceStatus = "Idle" | "Loading" | "Ready" | "Error"
export type ResourceInstance<T> = {
	Set : (self : ResourceInstance<T>, newValue : T) -> (),
	GetStatus : (self : ResourceInstance<T>) -> ResourceStatus,
	SetStatus : (self : ResourceInstance<T>, newStatus : ResourceStatus) -> (),
	GetError : (self : ResourceInstance<T>) -> any,
	SetError : (self : ResourceInstance<T>, newError : any) -> (),
	Refresh : (self : ResourceInstance<T>) -> (),
} & BaseState<T>

export type BezierInstance<T> = {
	Set : (self : BezierInstance<T>, newValue : any) -> (),
	GetOrigin : (self : BezierInstance<T>) -> any,
	SetOrigin : (self : BezierInstance<T>, newOrigin : any) -> (),
	GetMidpoint : (self : BezierInstance<T>) -> any,
	SetMidpoint : (self : BezierInstance<T>, newMidpoint : any) -> (),
	GetTarget : (self : BezierInstance<T>) -> any,
	SetTarget : (self : BezierInstance<T>, newTarget : any) -> (),
	GetAlpha : (self : BezierInstance<T>) -> any,
	SetAlpha : (self : BezierInstance<T>, newAlpha : any) -> (),
} & BaseState<T>

export type LerpInstance<T> = {} & BaseState<T>

export type MatchInstance<T> = {} & BaseState<T>

export type RenderedInstance<T> = {} & BaseState<T>

export type ForPairsInstance<T> = {} & BaseState<T>

export type SpringInstance<T> = {
	Set : (self : SpringInstance<T>, newValue : T) -> (),
	SetTarget : (self : SpringInstance<T>, newTarget : T) -> (),
	GetVelocity : (self : SpringInstance<T>) -> T,
	SetVelocity : (self : SpringInstance<T>, newVelocity : T) -> (),
	GetSpeed : (self : SpringInstance<T>) -> any,
	SetSpeed : (self : SpringInstance<T>, newSpeed : any) -> (),
	GetDampening : (self : SpringInstance<T>) -> any,
	SetDampening : (self : SpringInstance<T>, newDampening : any) -> (),
	RandomizeSpeed : (self : SpringInstance<T>, change : number) -> SpringInstance<T>,
	RandomizeDampening : (self : SpringInstance<T>, change : number) -> SpringInstance<T>,
} & BaseState<T>

export type TweenInstance<T> = {
	Set : (self : TweenInstance<T>, newValue : T) -> (),
	SetTarget : (self : TweenInstance<T>, newTarget : T) -> (),
	GetTweenInfo : (self : TweenInstance<T>) -> any,
	SetTweenInfo : (self : TweenInstance<T>, newTweenInfo : any) -> (),
	RandomizeTime : (self : TweenInstance<T>, change : number) -> TweenInstance<T>,
} & BaseState<T>

-- Memory
export type ScopeInstance = {
	New : <T>(self : ScopeInstance, class : T & (InhibitClassNames<T> | "" | Instance), properties : NewProperties<T>, from : any?) -> ResolveNewClass<T>,
	Rendered : (self : ScopeInstance, callback : (number) -> any?) -> RenderedInstance<any>,
	Value : (self : ScopeInstance, initialValue : any) -> ValueInstance<any>,
	Spring : (self : ScopeInstance, value : BaseState<any> | any, speed : number, dampening : number) -> SpringInstance<any>,
	Tween : (self : ScopeInstance, value : BaseState<any> | any, tweenInformation : TweenInfo) -> TweenInstance<any>,
	Computed : (self : ScopeInstance, callback : ((value : ValueInstance<any>) -> any) -> any?) -> ComputedInstance<any>,
	ForPairs : (self : ScopeInstance, trackedValue : ValueInstance<any>, callback : (use : (any) -> any, index : any, value : any, entryScope : ScopeInstance) -> any?, isEqual : ((oldValue : any, newValue : any) -> boolean)?) -> ForPairsInstance<any>,
	Bezier : (self : ScopeInstance, alpha : any, origin : any, midpoint : any, target : any) -> BezierInstance<any>,
	MapValues : (self : ScopeInstance, userdata : {[any] : any}) -> {[any] : ValueInstance<any>},
	Lerp : (self : ScopeInstance, state : any, min : any, max : any) -> LerpInstance<any>,
	Match : (self : ScopeInstance, source : any, conditions : any) -> MatchInstance<any>,
	Not : (self : ScopeInstance, source : any) -> ComputedInstance<boolean>,
	And : (self : ScopeInstance, ...any) -> ComputedInstance<boolean>,
	Or : (self : ScopeInstance, ...any) -> ComputedInstance<boolean>,
	Hold : (self : ScopeInstance, target : any, interval : any) -> BaseState<any>,
	Delay : (self : ScopeInstance, source : any, delayTime : any) -> BaseState<any>,
	Randomizer : (self : ScopeInstance, min : any, max : any, updateInterval : any) -> BaseState<number>,
	Derivative : (self : ScopeInstance, mover : any) -> BaseState<any>,
	Sequenced : (self : ScopeInstance, sequence : {{any}}, properties : {[string] : any}?) -> BaseState<any>,
	Resource : (self : ScopeInstance, callback : () -> any) -> ResourceInstance<any>,
	OnChanged : (self : ScopeInstance, object : any, callback : (propertyChanged : string, newValue : any) -> nil) -> RBXScriptConnection,
	OnAttributeChanged : (self : ScopeInstance, attributeName : string) -> (...any) -> RBXScriptConnection,
	OnEvent : (self : ScopeInstance, eventName : string) -> (...any) -> RBXScriptConnection,

	InnerScope : (self : ScopeInstance, scopedObjects : {[string] : any}?) -> ScopeInstance,
	AddObject : <T>(self : ScopeInstance, object : T) -> (T),
	RemoveObject : (self : ScopeInstance, object : any) -> (),
	CleanInnerScopes : (self : ScopeInstance) -> (),
	Destroy : (self : ScopeInstance) -> (),
}

return {}
